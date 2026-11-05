# -*- coding: utf-8 -*-
"""
Schema Extractor and Profiler for Business Data
"""
import os
import glob
import pandas as pd

class SchemaExtractor:
    def __init__(self, data_dir: str):
        self.data_dir = data_dir

    def get_business_files(self, biz_id: str) -> list:
        biz_path = os.path.join(self.data_dir, "data", biz_id)
        if not os.path.exists(biz_path):
            biz_path = os.path.join(self.data_dir, biz_id)
        if not os.path.exists(biz_path):
            return []
        return glob.glob(os.path.join(biz_path, "*"))

    def extract_summary(self, biz_id: str) -> dict:
        files = self.get_business_files(biz_id)
        return {
            "business_id": biz_id,
            "total_files": len(files),
            "files": [os.path.basename(f) for f in files]
        }
