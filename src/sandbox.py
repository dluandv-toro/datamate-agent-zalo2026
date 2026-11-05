# -*- coding: utf-8 -*-
"""
Execution Sandbox for Zalo AI Challenge 2026 - DataMate
"""
import subprocess
import tempfile
import json
import re
import os
import sys

class ExecutionSandbox:
    def __init__(self, timeout_sec: int = 30):
        self.timeout_sec = timeout_sec

    def execute(self, code_str: str) -> dict:
        with tempfile.NamedTemporaryFile(suffix=".py", delete=False, mode="w", encoding="utf-8") as f:
            f.write(code_str)
            script_path = f.name
        try:
            res = subprocess.run(
                [sys.executable, script_path],
                capture_output=True,
                text=True,
                timeout=self.timeout_sec,
                encoding="utf-8"
            )
            stdout, stderr = res.stdout.strip(), res.stderr.strip()
            if res.returncode == 0:
                match = re.search(r'RESULT_JSON\s*=\\s*(\{.*\})', stdout, re.DOTALL)
                if match:
                    return {"success": True, "result": json.loads(match.group(1)), "stdout": stdout, "stderr": ""}
                return {"success": False, "result": None, "stdout": stdout, "stderr": "No RESULT_JSON found"}
            return {"success": False, "result": None, "stdout": stdout, "stderr": stderr}
        except subprocess.TimeoutExpired:
            return {"success": False, "result": None, "stdout": "", "stderr": f"Timeout ({self.timeout_sec}s)"}
        except Exception as e:
            return {"success": False, "result": None, "stdout": "", "stderr": str(e)}
        finally:
            if os.path.exists(script_path):
                try: os.remove(script_path)
                except Exception: pass
