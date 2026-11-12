"""pytest configuration: add project root to sys.path so `from src.xxx import ...` works
regardless of where pytest is invoked from.
"""
import sys
from pathlib import Path

# Insert the repo root (parent of this file) at the front of the path
sys.path.insert(0, str(Path(__file__).parent))
