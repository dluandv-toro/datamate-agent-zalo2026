# -*- coding: utf-8 -*-
"""
Evaluator for Penalized Accuracy according to Zalo AI Challenge 2026 - DataMate
"""
import unicodedata
import re
from collections import Counter

def normalize_string(s) -> str:
    if s is None:
        return ""
    s = unicodedata.normalize('NFC', str(s)).strip().lower()
    s = re.sub(r'[^\w\s]', '', s)
    return re.sub(r'\s+', ' ', s).strip()

def compare_number(pred, ref, is_currency=True) -> bool:
    try:
        p_val, r_val = float(pred), float(ref)
        return round(p_val) == round(r_val) if is_currency else round(p_val, 2) == round(r_val, 2)
    except (ValueError, TypeError):
        return False

def compare_percent(pred, ref) -> bool:
    try:
        return round(float(pred), 2) == round(float(ref), 2)
    except (ValueError, TypeError):
        return False

def compare_date(pred, ref) -> bool:
    return str(pred).strip() == str(ref).strip()

def compare_boolean(pred, ref) -> bool:
    if isinstance(pred, str): pred = pred.lower() in ['true', '1', 'yes', 'đúng']
    if isinstance(ref, str): ref = ref.lower() in ['true', '1', 'yes', 'đúng']
    return bool(pred) is bool(ref)

def compare_list(pred, ref) -> bool:
    if not isinstance(pred, (list, tuple)) or not isinstance(ref, (list, tuple)) or len(pred) != len(ref):
        return False
    for p, r in zip(pred, ref):
        try:
            if round(float(p), 2) != round(float(r), 2): return False
        except (ValueError, TypeError):
            if normalize_string(p) != normalize_string(r): return False
    return True

def compare_table(pred, ref) -> bool:
    if not isinstance(pred, dict) or not isinstance(ref, dict): return False
    p_cols, r_cols = pred.get("columns", []), ref.get("columns", [])
    if len(p_cols) != len(r_cols) or [normalize_string(c) for c in p_cols] != [normalize_string(c) for c in r_cols]:
        return False
    p_rows, r_rows = pred.get("rows", []), ref.get("rows", [])
    if len(p_rows) != len(r_rows): return False
    def to_tuple(row):
        t = []
        for v in row:
            try: t.append(round(float(v), 2))
            except (ValueError, TypeError): t.append(normalize_string(v))
        return tuple(t)
    return Counter([to_tuple(r) for r in p_rows]) == Counter([to_tuple(r) for r in r_rows])

def compare_string(pred, ref, aliases=None) -> bool:
    p_norm, r_norm = normalize_string(pred), normalize_string(ref)
    if p_norm == r_norm: return True
    if aliases and isinstance(aliases, list):
        for a in aliases:
            if p_norm == normalize_string(a): return True
    return False

def evaluate_item(pred_item: dict, ref_item: dict) -> str:
    if not pred_item or pred_item.get("type") == "abstain": return "abstain"
    ref_type, ref_ans = ref_item.get("type"), ref_item.get("answer")
    pred_type, pred_ans = pred_item.get("type"), pred_item.get("answer")
    if ref_type == "unanswerable" or ref_ans is None:
        return "correct" if pred_type == "unanswerable" else "wrong"
    if pred_type != ref_type: return "wrong"
    matched = False
    if ref_type == "number": matched = compare_number(pred_ans, ref_ans)
    elif ref_type == "percent": matched = compare_percent(pred_ans, ref_ans)
    elif ref_type == "date": matched = compare_date(pred_ans, ref_ans)
    elif ref_type == "boolean": matched = compare_boolean(pred_ans, ref_ans)
    elif ref_type == "string": matched = compare_string(pred_ans, ref_ans, ref_item.get("alias", []))
    elif ref_type == "list": matched = compare_list(pred_ans, ref_ans)
    elif ref_type == "table": matched = compare_table(pred_ans, ref_ans)
    return "correct" if matched else "wrong"

def compute_penalized_accuracy(predictions: list, references: list) -> dict:
    pred_map = {item["id"]: item for item in predictions}
    total = len(references)
    n_c = n_w = n_a = 0
    for ref in references:
        pred = pred_map.get(ref["id"], {"id": ref["id"], "type": "abstain"})
        res = evaluate_item(pred, ref)
        if res == "correct": n_c += 1
        elif res == "wrong": n_w += 1
        else: n_a += 1
    pa = (n_c - n_w) / total if total > 0 else 0.0
    return {"total": total, "correct": n_c, "wrong": n_w, "abstain": n_a, "penalized_accuracy": pa}
