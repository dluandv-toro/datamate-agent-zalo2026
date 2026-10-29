## PR Summary

* [ ] New Feature
* [ ] Bug fix (Logic / Data parser)
* [ ] Prompt Experiment / Model Configuration
* [ ] Performance / Docker Optimization

### Detailed Description

---

## Local Validation Results

* Test dataset: `training/` (or a subset of ... questions)
* **PA Score before changes:** `...`
* **PA Score after changes:** `...` (Increased / Decreased / Unchanged)
* `abstain` selection rate: `... %`
* Average processing speed: `... s/question`

---

## ✅ Mandatory Pre-Merge Checklist

* [ ] Code strictly complies with the **fully offline** execution rule (no external API calls).
* [ ] Output format perfectly matches all data types in the Rulebook (number, percent, date, list, table, unanswerable, abstain).
* [ ] No junk files (`.sqlite`, `.csv`, `.xlsx`, checkpoint weights) accidentally committed.
* [ ] Successfully ran `evaluator.py` without code crashing.
