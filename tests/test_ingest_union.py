from contextlib import closing

import duckdb
from openpyxl import Workbook

from src import ingest


def test_monthly_workbook_unions_optional_ingest_columns(tmp_path):
    folder = tmp_path / "data" / "shop"
    folder.mkdir(parents=True)
    workbook = Workbook()
    workbook.active.title = "Tháng 01.2026"
    workbook.active.append(["Ngày", "Số tiền"])
    workbook.active.append(["2026-01-01", "10"])
    february = workbook.create_sheet("Tháng 02.2026")
    february.append(["Ngày", "Số tiền"])
    february.append(["2026-02-01", "20 tiền mặt"])
    workbook.save(folder / "SoChiTieu.xlsx")

    db, meta = ingest.load_business(tmp_path, "shop")
    with closing(db):
        assert [t["name"] for t in meta["tables"]] == ["sochitieu_all"]
        assert db.execute('SELECT "Số tiền", "Số tiền (đơn vị ghi kèm)", _sheet FROM sochitieu_all ORDER BY "Ngày"').fetchall() == [
            (10, None, "Tháng 01.2026"), (20, "tiền mặt", "Tháng 02.2026"),
        ]


def test_union_names_avoid_tables_and_other_union_groups(tmp_path):
    folder = tmp_path / "data" / "shop"
    folder.mkdir(parents=True)
    for month in ["01", "02", "03", "04"]:
        header = "Ngày,Số tiền" if month in ("01", "02") else "Ngày,Số lượng"
        (folder / f"chi_thang_{month}_2026.csv").write_text(f"{header}\n2026-{month}-01,10\n")
    (folder / "chi_all.csv").write_text("Ngày,Số tiền\n2025-12-01,100\n")

    db, meta = ingest.load_business(tmp_path, "shop")
    with closing(db):
        assert {t["name"]: t["rows"] for t in meta["tables"]} == {
            "chi_all": 1, "chi_all_2": 2, "chi_all_3": 2,
        }


def test_union_failure_keeps_sources_and_continues(tmp_path, monkeypatch, capsys):
    folder = tmp_path / "data" / "shop"
    folder.mkdir(parents=True)
    for name in ("chi", "thu"):
        for month in ("01", "02"):
            (folder / f"{name}_thang_{month}_2026.csv").write_text(f"Ngày,Số tiền\n2026-{month}-01,10\n")

    execute = duckdb.DuckDBPyConnection.execute

    def fail_one_view(db, sql, *args, **kwargs):
        if sql.startswith('CREATE VIEW "chi_all"'):
            raise duckdb.CatalogException("forced view failure")
        return execute(db, sql, *args, **kwargs)

    monkeypatch.setattr(duckdb.DuckDBPyConnection, "execute", fail_one_view)
    db, meta = ingest.load_business(tmp_path, "shop")
    with closing(db):
        assert {t["name"] for t in meta["tables"]} == {"chi_thang_01_2026", "chi_thang_02_2026", "thu_all"}
        assert 'chi_all is unavailable. Use: "chi_thang_01_2026", "chi_thang_02_2026"' in ingest.schema_text(meta)
        assert "forced view failure" in capsys.readouterr().out
