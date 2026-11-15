"""Offline JSONL comparison and SQL text parsing. No database or inference."""
import csv
import hashlib
import json
import logging
import math
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

import sqlglot
from sqlglot import exp
logging.getLogger('sqlglot').setLevel(logging.ERROR)

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from src.scoring import answers_match

OUT = ROOT / 'docs/eda_submission'
SHARED = {'_base', 'products', '_extras', '_toppings', '_lines', 'sales',
          '_conversion', '_conversion0', '_conversions', 'walk', '_headers',
          '_aliases', '_products', '_o', 'orders', 'trade_ins', 'repairs', 'staff', '_adjust'}


def load(path):
    return [json.loads(s) for s in path.read_text(encoding='utf-8-sig').splitlines() if s.strip()]


def count(rows):
    c = Counter(r['status'] for r in rows)
    n = len(rows)
    answered = c['correct'] + c['wrong']
    return dict(total=n, correct=c['correct'], wrong=c['wrong'], abstain=c['abstain'],
                wrong_rate=round(c['wrong']/n, 4) if n else 0,
                abstain_rate=round(c['abstain']/n, 4) if n else 0,
                answered_accuracy=round(c['correct']/answered, 4) if answered else None)


def grouped(rows, key):
    groups = defaultdict(list)
    for row in rows:
        groups[row[key]].append(row)
    return {name: count(items) for name, items in sorted(groups.items())}


def exact_match(pred, gold):
    if gold['type'] in ('number', 'percent'):
        return pred['type'] == gold['type'] and math.isclose(
            pred['answer'], gold['answer'], rel_tol=1e-12, abs_tol=1e-8)
    matched = answers_match(pred, gold)
    if matched and gold['type'] == 'list':
        for actual, expected in zip(pred['answer'], gold['answer']):
            if isinstance(expected, (int, float)) and not isinstance(expected, bool):
                if not math.isclose(actual, expected, rel_tol=1e-12, abs_tol=1e-8):
                    return False
    return matched


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    paths = ['groundtruth/groundtruth.jsonl', 'submission.jsonl', 'public_test/questions.jsonl']
    arrays = [load(ROOT/path) for path in paths]
    gold, pred, questions = [{r['id']: r for r in items} for items in arrays]
    assert set(gold) == set(pred) == set(questions), 'ID sets differ'
    assert all(len(items) == len({r['id'] for r in items}) for items in arrays), 'Duplicate ID'
    # Reviewed labels describe this checkpoint only; they are never used by inference.
    annotations = json.loads((OUT/'groups.json').read_text())
    sqls = {}
    for path in sorted((ROOT/'groundtruth/query').glob('*.sql')):
        text = path.read_text()
        matches = list(re.finditer(r'^-- id: (\S+) \|', text, re.M))
        for i, match in enumerate(matches):
            block = text[match.start():matches[i+1].start() if i+1 < len(matches) else len(text)]
            sql = '\n'.join(s for s in block.splitlines() if not s.startswith('--')).strip()
            assert match[1] not in sqls
            sqls[match[1]] = dict(sql=sql, sql_file=str(path.relative_to(ROOT)),
                                 sql_line=text[:match.start()].count('\n')+1)
    assert set(sqls) == set(questions)
    rows = []
    for qid, question in questions.items():
        g, p = gold[qid], pred[qid]
        status = 'abstain' if p['type'] == 'abstain' else 'correct' if exact_match(p, g) else 'wrong'
        row = dict(**question, gold=g, pred=p, status=status, **sqls[qid],
                   tail='', template='unanswerable', ctes=[], features=[],
                   error_group='', abstain_group='')
        row.update(annotations.get(qid, {}))
        if row['sql']:
            tree = sqlglot.parse_one(row['sql'], read='duckdb')
            row['ctes'] = [cte.alias for cte in tree.find_all(exp.CTE)]
            tail = tree.copy()
            with_clause = tail.args.get('with_')
            if with_clause:
                with_clause.set('expressions', [c for c in with_clause.expressions if c.alias not in SHARED])
                if not with_clause.expressions:
                    tail.set('with_', None)
            row['tail'] = tail.sql(dialect='duckdb', pretty=True)
            normalized = tail.copy()
            for literal in list(normalized.find_all(exp.Literal)):
                if literal.is_string:
                    literal.replace(exp.Literal.string('?'))
            row['template'] = normalized.sql(dialect='duckdb')
            s = row['tail'].lower()
            features = {
                'SUM(qty)': bool(re.search(r'sum\([^)]*\bqty\b', s)),
                'SUM(amount)': bool(re.search(r'sum\([^)]*\bamount\b', s)),
                'Orders grain': bool(re.search(r'\b(from|join)\s+orders\b', s)),
                'ORDER BY / ranking': 'order by' in s,
                'Extra question CTEs': bool(tail.args.get('with_')),
                'Unit conversion in shared SQL': bool(set(row['ctes']) & {'_conversion', '_conversion0', '_conversions'}),
                'Ratio / division': bool(list(tail.find_all(exp.Div))),
            }
            row['features'] = [name for name, present in features.items() if present]
        if status == 'wrong':
            assert row['error_group'], f'{qid}: mismatch not reviewed; update groups.json'
        if status == 'abstain':
            assert row['abstain_group'], f'{qid}: abstain not reviewed; update groups.json'
        if status == 'correct':
            assert qid not in annotations, f'{qid}: stale checkpoint annotation'
        rows.append(row)
    templates = defaultdict(list)
    for row in rows:
        templates[row['template']].append(row)
    template_stats = [dict(template=key, **count(items)) for key, items in templates.items()]
    template_stats.sort(key=lambda x: (x['wrong'], x['abstain']), reverse=True)
    features = {name: {'with': count([r for r in rows if name in r['features']]),
                       'without': count([r for r in rows if r['sql'] and name not in r['features']])}
                for name in sorted({f for r in rows for f in r['features']})}
    integrity = {path: dict(rows=len(items), unique_ids=len({r['id'] for r in items}),
                            sha256=hashlib.sha256((ROOT/path).read_bytes()).hexdigest())
                 for path, items in zip(paths, arrays)}
    summary = dict(metrics=count(rows), integrity=integrity, by_business=grouped(rows, 'business_id'),
                   features=features, templates=template_stats, sql_coverage=sum(bool(r['sql']) for r in rows),
                   error_groups=grouped([r for r in rows if r['status']=='wrong'], 'error_group'),
                   abstain_groups=grouped([r for r in rows if r['status']=='abstain'], 'abstain_group'))
    (OUT/'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2)+'\n')
    (OUT/'details.jsonl').write_text(''.join(json.dumps(r, ensure_ascii=False)+'\n' for r in rows))
    fields = ['id', 'business_id', 'question', 'as_of_date', 'status', 'gold', 'pred',
              'error_group', 'abstain_group', 'features', 'sql_file', 'sql_line', 'tail', 'sql']
    with (OUT/'details.csv').open('w', newline='', encoding='utf-8-sig') as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, extrasaction='ignore')
        writer.writeheader()
        for row in rows:
            writer.writerow({k: json.dumps(v, ensure_ascii=False) if isinstance(v, (list, dict)) else v
                             for k, v in row.items()})
    print(json.dumps(summary['metrics'], ensure_ascii=False))


if __name__ == '__main__':
    main()
