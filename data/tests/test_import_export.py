import csv
import json
import shutil
import subprocess
import sys
from decimal import Decimal
from pathlib import Path

import pytest

from data.csvio import read_rows
from data.export_snapshot import build_snapshot
from data.import_db import import_dir

FIX = Path(__file__).parent / "fixtures"
ROOT = Path(__file__).resolve().parents[2]
TABLES = ["sources", "governorates", "wilayats", "crops", "crop_requirements", "crop_stages", "crop_kc_monthly", "crop_water_params", "crop_field_trials", "banned_pesticides",
          "crop_nutrient_uptake", "tree_nutrient_rates", "fertilizer_products", "soil_test_classes", "nutrient_recovery", "research_library", "innovative_practices",
          "omani_crop_production", "pests", "crop_pests", "crop_planting_windows", "crop_chill"]


def copy_valid(tmp_path):
    dst = tmp_path / "set"
    shutil.copytree(FIX / "valid", dst)
    return dst


def set_cell(d, filename, row, column, value):
    p = d / filename
    with p.open(newline="", encoding="utf-8") as f:
        rows = list(csv.reader(f))
    rows[row - 1][rows[0].index(column)] = value
    with p.open("w", newline="", encoding="utf-8") as f:
        csv.writer(f).writerows(rows)


def counts(conn):
    return {t: conn.execute(f"select count(*) from {t}").fetchone()[0] for t in TABLES}


def expected_counts():
    return {t: len(read_rows(FIX / "valid" / f"{t}.csv")) for t in TABLES}


def test_import_counts_and_idempotent(db):
    exp = expected_counts()
    assert import_dir(FIX / "valid", db) == exp
    assert counts(db) == exp
    assert import_dir(FIX / "valid", db) == exp
    assert counts(db) == exp


def test_import_types(db):
    import_dir(FIX / "valid", db)
    t_min, textures = db.execute(
        "select t_min, textures::text[] from crop_requirements where crop_id='tomato'").fetchone()
    assert t_min == Decimal("10") and textures == ["sand", "loam"]
    cats = db.execute("select categories::text[] from crops where id='lime'").fetchone()[0]
    assert cats == ["fruit", "tree"]
    assert db.execute("select reviewed_at is not null from governorates where id='muscat'").fetchone()[0]


def test_import_excel_fixture_same_as_valid(db):
    import_dir(FIX / "excel", db)
    assert counts(db) == expected_counts()


def test_import_rejects_invalid(committed_db, tmp_path):
    d = copy_valid(tmp_path)
    set_cell(d, "crop_stages.csv", 2, "kc", "9.9")
    with pytest.raises(ValueError) as e:
        import_dir(d, committed_db)
    assert "kc" in str(e.value)
    committed_db.rollback()
    assert all(n == 0 for n in counts(committed_db).values())


def test_import_rolls_back_on_db_error(committed_db, tmp_path):
    import psycopg
    d = copy_valid(tmp_path)
    # Force a DB-level failure mid-import (last table missing): earlier tables must roll back.
    committed_db.execute("drop table crop_stages")
    committed_db.commit()
    with pytest.raises(psycopg.Error):
        import_dir(d, committed_db)
    committed_db.rollback()
    assert committed_db.execute("select count(*) from sources").fetchone()[0] == 0


def test_import_updates_changed_value(committed_db, tmp_path):
    d = copy_valid(tmp_path)
    import_dir(d, committed_db)
    committed_db.commit()
    set_cell(d, "crops.csv", 2, "name_en", "Tomato (garden)")
    import_dir(d, committed_db)
    committed_db.commit()
    assert committed_db.execute("select name_en from crops where id='tomato'").fetchone()[0] == "Tomato (garden)"
    assert counts(committed_db) == expected_counts()


def test_cli_import_commits(committed_db, pg_cluster):
    r = subprocess.run(
        [sys.executable, "-m", "data.import_db", str(FIX / "valid"), "--dsn",
         f"{committed_db.info.dsn}"], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stderr
    committed_db.rollback()
    assert counts(committed_db) == expected_counts()


def test_snapshot_shape():
    s = build_snapshot(FIX / "valid", now="2026-11-03T00:00:00+00:00")
    assert s["schema_version"] == 1
    assert s["generated_at"] == "2026-11-03T00:00:00+00:00"
    assert len(s["sources"]) == 2 and len(s["governorates"]) == 2 and len(s["wilayats"]) == 2
    tomato = next(c for c in s["crops"] if c["id"] == "tomato")
    assert "crop_id" not in tomato["requirements"]
    assert tomato["requirements"]["t_min"] == 10 and tomato["requirements"]["textures"] == ["sand", "loam"]
    assert tomato["requirements"]["chill_hours_min"] is None
    assert tomato["requirements"]["status"] == "draft" and tomato["requirements"]["source_id"] == "src_a"
    seqs = [st["seq"] for st in tomato["stages"]]
    assert seqs == sorted(seqs) and len(seqs) >= 2
    assert all("crop_id" not in st for st in tomato["stages"])
    assert tomato["stages"][0]["kc"] == 0.6 and tomato["stages"][0]["status"] == "draft"
    assert tomato["categories"] == ["vegetable"]
    muscat = next(g for g in s["governorates"] if g["id"] == "muscat")
    assert muscat["reviewed_at"] == "2026-10-01" and muscat["status"] == "published"
    lime = next(c for c in s["crops"] if c["id"] == "lime")
    assert lime["requirements"] is None or isinstance(lime["requirements"], dict)


def test_snapshot_numbers_are_json_numbers():
    s = build_snapshot(FIX / "valid", now="x")
    text = json.dumps(s, default=str)
    back = json.loads(text)
    tomato = next(c for c in back["crops"] if c["id"] == "tomato")
    assert isinstance(tomato["requirements"]["t_min"], int)
    assert isinstance(tomato["stages"][0]["kc"], float)


def test_snapshot_rejects_invalid(tmp_path):
    d = copy_valid(tmp_path)
    set_cell(d, "crop_stages.csv", 2, "kc", "9.9")
    with pytest.raises(ValueError):
        build_snapshot(d)


def test_snapshot_cli_writes_unescaped_arabic(tmp_path):
    out = tmp_path / "out" / "knowledge.json"
    r = subprocess.run([sys.executable, "-m", "data.export_snapshot", str(FIX / "valid"),
                        "--out", str(out)], cwd=ROOT, capture_output=True, text=True)
    assert r.returncode == 0, r.stderr
    text = out.read_text(encoding="utf-8")
    assert "طماطم" in text and "\\u0637" not in text
    assert json.loads(text)["schema_version"] == 1


# --- final review: CSV is the source of truth for status (ruling F1) ---
def _status(conn, table, where):
    return conn.execute(f"select status::text from {table} where {where}").fetchone()[0]


def test_import_keeps_published_when_csv_says_reviewed(committed_db, tmp_path):
    d = copy_valid(tmp_path)
    set_cell(d, "crops.csv", 2, "status", "reviewed")
    set_cell(d, "crops.csv", 2, "reviewed_by", "test-reviewer")
    set_cell(d, "crops.csv", 2, "reviewed_at", "2026-10-01")
    import_dir(d, committed_db)
    committed_db.commit()
    # Admin publishes in the DB (admin-panel shortcut), CSV still says reviewed.
    committed_db.execute("update crops set status='published' where id='tomato'")
    committed_db.commit()
    import_dir(d, committed_db)
    committed_db.commit()
    assert _status(committed_db, "crops", "id='tomato'") == "published"
    assert _status(committed_db, "crops", "id='lime'") == "draft"


def test_import_draft_in_csv_unpublishes(committed_db, tmp_path):
    d = copy_valid(tmp_path)
    import_dir(d, committed_db)
    committed_db.commit()
    assert _status(committed_db, "governorates", "id='muscat'") == "published"
    set_cell(d, "governorates.csv", 2, "status", "draft")
    import_dir(d, committed_db)
    committed_db.commit()
    assert _status(committed_db, "governorates", "id='muscat'") == "draft"


def test_import_csv_published_publishes(committed_db, tmp_path):
    d = copy_valid(tmp_path)
    import_dir(d, committed_db)
    committed_db.commit()
    set_cell(d, "crops.csv", 2, "status", "published")
    set_cell(d, "crops.csv", 2, "reviewed_by", "test-reviewer")
    set_cell(d, "crops.csv", 2, "reviewed_at", "2026-10-01")
    import_dir(d, committed_db)
    committed_db.commit()
    assert _status(committed_db, "crops", "id='tomato'") == "published"


# --- final review: demo set (ruling F2) ---
DEMO = ROOT / "data" / "demo"


def test_demo_set_is_valid_marked_and_all_draft():
    s = build_snapshot(DEMO, now="x")
    assert [src["id"] for src in s["sources"]] == ["demo"]
    src = s["sources"][0]
    assert src["title"] == "بيانات تجريبية — ليست حقيقية / SAMPLE DATA — not real"
    assert src["url"] is None and src["type"] == "other" and src["reliability"] == 1
    rows = s["governorates"] + s["wilayats"] + s["crops"]
    rows += [c["requirements"] for c in s["crops"] if c["requirements"]]
    rows += [st for c in s["crops"] for st in c["stages"]]
    assert rows and all(r["status"] == "draft" and r["source_id"] == "demo" for r in rows)
    assert {c["id"] for c in s["crops"]} == {"tomato", "lime"}
    for c in s["crops"]:
        assert "قيم تجريبية للعرض فقط" in c["notes_ar"]
        assert "Demo values for display only" in c["notes_en"]


def test_bundled_asset_matches_seed_set():
    # Task 10: the bundled snapshot is built from the real (draft) seed set in data/.
    asset = json.loads((ROOT / "app" / "assets" / "seed" / "knowledge.json").read_text(encoding="utf-8"))
    expected = json.loads(json.dumps(build_snapshot(ROOT / "data", now=asset["generated_at"]), default=str))
    assert asset == expected


def test_snapshot_kc_monthly_nested_sorted():
    s = build_snapshot(FIX / "valid", now="x")
    by_id = {c["id"]: c for c in s["crops"]}
    months = by_id["tomato"]["kc_monthly"]
    assert [m["month"] for m in months] == [1, 2, 3]
    assert all("crop_id" not in m for m in months)
    assert months[1]["kc"] == 0.72 and months[0]["status"] == "draft"
    assert by_id["lime"]["kc_monthly"] == []


def test_snapshot_carries_the_field_trial_flag():
    snap = build_snapshot(Path("data"), now="x")
    by_id = {c["id"]: c for c in snap["crops"]}
    assert by_id["strawberry"]["field_trial"]["note_ar"] == "الفراولة شتاءً"
    assert by_id["thyme"]["field_trial"] is not None
    assert by_id["tomato"]["field_trial"] is None
