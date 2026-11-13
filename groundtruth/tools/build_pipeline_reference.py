"""Export and verify 14 DuckDB SQL files against Pipeline.load_shops' schema."""
import argparse
import json
import re
import sys
from pathlib import Path

import duckdb

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT))
from src.ingest import load_business
from src.sqlexec import run_sql,to_answer
from src.scoring import _num_eq
from build_reference import dump_jsonl,pretty_sql,name_key,rulebook_metadata
from pipeline_queries import make_layer,duck_sql


def equivalent(a,b):
    if isinstance(a,bool) or isinstance(b,bool):return type(a)==type(b) and a==b
    if isinstance(a,(float,int)) and isinstance(b,(float,int)):return _num_eq(a,b)
    if isinstance(a,str) and isinstance(b,str):
        if re.fullmatch(r'\d{4}-\d{2}(-\d{2})?',a) or re.fullmatch(r'\d{4}-\d{2}(-\d{2})?',b):return a==b
        return name_key(a)==name_key(b)
    if isinstance(a,list) and isinstance(b,list):return len(a)==len(b) and all(equivalent(x,y) for x,y in zip(a,b))
    if isinstance(a,dict) and isinstance(b,dict) and 'rows' in a and 'rows' in b:
        return equivalent(sorted(a['rows'],key=lambda r:str(name_key(r[0]))),sorted(b['rows'],key=lambda r:str(name_key(r[0]))))
    return a==b


def pipeline_db(data,b,folder,reuse):
    path=folder/f'{b}.duckdb';meta_path=folder/f'{b}_schema.json'
    if reuse and path.exists() and meta_path.exists():return duckdb.connect(str(path),read_only=True),json.loads(meta_path.read_text())
    db,meta=load_business(data,b,canon=False)
    # Cache is disposable; never remove user data or a source database.
    if path.exists():path.unlink()
    db.execute("ATTACH '"+str(path.resolve()).replace("'","''")+"' AS saved")
    db.execute('COPY FROM DATABASE memory TO saved');db.execute('DETACH saved')
    meta_path.write_text(json.dumps(meta,ensure_ascii=False,default=str,indent=2)+'\n')
    return db,meta


def build(data=ROOT/'public_test',output=ROOT/'groundtruth'/'query',businesses=None,reuse=False):
    root=output.parent;folder=root/'.cache'/'pipeline';folder.mkdir(parents=True,exist_ok=True)
    rulebook=rulebook_metadata(data)
    reference_report=json.loads((root/'audit'/'recalculation_report.json').read_text())
    if reference_report.get('rulebook',{}).get('sha256') != rulebook['sha256']:
        raise ValueError('Reference answers were built with a different rulebook; rebuild the reference first')
    refs=[json.loads(s) for s in (root/'audit'/'reference_recalculated.jsonl').read_text().splitlines()]
    businesses=businesses or sorted({r['business_id'] for r in refs})
    errors=[];result=[];files={};counts={}
    for b in businesses:
        db,meta=pipeline_db(data,b,folder,reuse)
        try:
            db.execute('SET enable_external_access=false')
            layer=make_layer(b,meta)
            rows=sorted([r for r in refs if r['business_id']==b],key=lambda r:r['question_index'])
            parts=[f'-- {b}: DuckDB SQL over the tables exposed to the pipeline LLM.',
                   '-- Load with src.ingest.load_business(public_test, business_id, canon=False).',
                   '-- Every question is one standalone read-only SELECT/WITH.',
                   '-- CTEs normalize the original columns inside each query; no reference tables are required.',
                   '-- Schema sources: '+', '.join(t['name'] for t in meta['tables']),'']
            checked=0
            for r in rows:
                parts.extend([f"-- id: {r['id']} | index: {r['question_index']} | as_of_date: {r['as_of_date']}",f"-- question: {r['question']}",f"-- TYPE: {r['type']}"])
                if r['sql'] is None:
                    parts.extend(['-- unanswerable: '+r['reason'],'']);result.append({**r,'dialect':'duckdb'});continue
                sql=layer.inline(duck_sql(r['sql']))
                if r['type']=='boolean':sql='SELECT CAST(result AS BOOLEAN) FROM ('+sql+') q(result)'
                try:
                    columns,values=run_sql(db,sql,timeout=60)
                    actual=to_answer(r['type'],columns,values)
                    if not equivalent(actual,r['answer']):
                        errors.append({'id':r['id'],'business_id':b,'question':r['question'],'expected':r['answer'],'actual':actual,'sql':sql})
                    else:checked+=1
                    result.append({**r,'sql':sql,'answer':actual,'dialect':'duckdb'})
                    parts.extend(['-- result: '+json.dumps(actual,ensure_ascii=False),pretty_sql(sql)+';',''])
                except Exception as e:
                    errors.append({'id':r['id'],'business_id':b,'question':r['question'],'error':str(e),'sql':sql})
            files[b]='\n'.join(parts);counts[b]={'questions':len(rows),'sql_executed_and_reconciled':checked,'unanswerable':sum(r['sql'] is None for r in rows)}
            print(b,counts[b],flush=True)
        finally:db.close()
    dump_jsonl(root/'audit'/'pipeline_errors.jsonl',errors)
    if errors:
        print(f'{len(errors)} SQL/value discrepancies; see groundtruth/audit/pipeline_errors.jsonl',flush=True)
        return False
    for b,content in files.items():(output/f'{b}.sql').write_text(content)
    dump_jsonl(root/'audit'/'reference_pipeline.jsonl',sorted(result,key=lambda r:r['id']))
    submission=[{'id':r['id'],'type':r['type'],**({'reason':r['reason']} if r['type']=='unanswerable' else {'answer':r['answer']})} for r in sorted(result,key=lambda r:r['id'])]
    if len(submission)==1000:
        dump_jsonl(root/'submission_dev001_dev014_full.jsonl',submission)
        ids={r['id'] for r in result if r['business_id']>='dev_007'}
        dump_jsonl(root/'submission_dev007_dev014_full.jsonl',[r for r in submission if r['id'] in ids])
    (root/'audit'/'pipeline_validation.json').write_text(json.dumps({'engine':'duckdb','loader':'src.ingest.load_business','canon_names':False,'official_score':None,'rulebook':rulebook,'businesses':counts,'errors':0},ensure_ascii=False,indent=2)+'\n')
    return True


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--data',type=Path,default=ROOT/'public_test');p.add_argument('--reuse-pipeline',action='store_true');p.add_argument('--business',nargs='*')
    a=p.parse_args();sys.exit(0 if build(a.data,businesses=a.business,reuse=a.reuse_pipeline) else 1)
