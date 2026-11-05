# -*- coding: utf-8 -*-
"""
Main Inference Agent for Zalo AI Challenge 2026 - DataMate
"""
import os
import sys
import json
import argparse
import time

def run_inference(data_dir: str, result_dir: str):
    os.makedirs(result_dir, exist_ok=True)
    logs_dir = os.path.join(result_dir, "logs")
    os.makedirs(logs_dir, exist_ok=True)

    questions_file = os.path.join(data_dir, "questions.jsonl")
    submission_file = os.path.join(result_dir, "submission.jsonl")

    if not os.path.exists(questions_file):
        print(f"Error: {questions_file} not found.")
        return

    print(f"Processing questions from {questions_file}...")
    with open(questions_file, "r", encoding="utf-8") as f_in, \
         open(submission_file, "w", encoding="utf-8") as f_out:
        for line in f_in:
            if not line.strip(): continue
            q = json.loads(line)
            # Default fallback: abstain to protect score
            ans = {"id": q["id"], "type": "abstain"}
            f_out.write(json.dumps(ans, ensure_ascii=False) + "\n")
            f_out.flush()

    print(f"Completed! Output written to {submission_file}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--data_dir", default="/data", help="Path to data directory")
    parser.add_argument("--result_dir", default="/result", help="Path to result directory")
    args = parser.parse_args()
    run_inference(args.data_dir, args.result_dir)
