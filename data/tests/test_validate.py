import csv
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

from data.csvio import read_rows
from data.validate import validate_dir

FIX = Path(__file__).parent / "fixtures"
ROOT = Path(__file__).resolve().parents[2]


def broken(tmp_path, filename, row, column, value):
    """Copy the valid set and overwrite one cell (row is the 1-based sheet row)."""
    dst = tmp_path / "set"
    shutil.copytree(FIX / "valid", dst)
    p = dst / filename
    with p.open(newline="", encoding="utf-8") as f:
        rows = list(csv.reader(f))
    rows[row - 1][rows[0].index(column)] = value
    with p.open("w", newline="", encoding="utf-8") as f:
        csv.writer(f).writerows(rows)
    return dst


def one_issue(d, file, row, column):
    issues = validate_dir(d)
    assert len(issues) == 1, issues
    i = issues[0]
    assert (i.file, i.row, i.column) == (file, row, column)
    assert i.message_ar and i.message_en
    return i


def test_valid_fixture_ok():
    assert validate_dir(FIX / "valid") == []


def test_excel_artifacts_ok():
    assert validate_dir(FIX / "excel") == []
    assert read_rows(FIX / "excel" / "crops.csv") == read_rows(FIX / "valid" / "crops.csv")


def test_ignores_non_knowledge_files(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    (d / "README.md").write_text("hi")
    (d / "notes.csv").write_text("garbage")
    assert validate_dir(d) == []


def test_missing_file(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    (d / "wilayats.csv").unlink()
    i = one_issue(d, "wilayats.csv", 0, "")
    assert "wilayats.csv" in i.message_en


def test_missing_column(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "sources.csv"
    p.write_text(p.read_text(encoding="utf-8").replace(",reliability", ""), encoding="utf-8")
    issues = validate_dir(d)
    assert any(i.file == "sources.csv" and i.column == "reliability" for i in issues)


CASES = [
    # id, file, row, column, value
    ("dup_id", "crops.csv", 3, "id", "tomato"),
    ("unknown_source", "crops.csv", 2, "source_id", "fao99"),
    ("unknown_governorate", "wilayats.csv", 2, "governorate_id", "nowhere"),
    ("unknown_crop_req", "crop_requirements.csv", 2, "crop_id", "ghost"),
    ("unknown_crop_stage", "crop_stages.csv", 4, "crop_id", "ghost"),
    ("dup_requirements_crop", None, None, None, None),
    ("bad_status", "crops.csv", 2, "status", "final"),
    ("bad_source_type", "sources.csv", 2, "type", "blog"),
    ("bad_category", "crops.csv", 2, "categories", "vegetable|rock"),
    ("empty_category", "crops.csv", 2, "categories", ""),
    ("bad_lifecycle", "crops.csv", 2, "lifecycle", "biennial"),
    ("bad_texture", "crop_requirements.csv", 2, "textures", "sand|gravel"),
    ("bad_stage", "crop_stages.csv", 2, "stage", "flowering"),
    ("non_numeric", "crop_requirements.csv", 2, "t_max", "hot"),
    ("non_integer", "crop_requirements.csv", 2, "alt_max", "1500.5"),
    ("reliability_range", "sources.csv", 2, "reliability", "4"),
    ("temp_order", "crop_requirements.csv", 2, "t_opt_low", "30"),
    ("kc_high", "crop_stages.csv", 3, "kc", "1.6"),
    ("kc_negative", "crop_stages.csv", 3, "kc", "-0.1"),
    ("kc_missing", "crop_stages.csv", 3, "kc", ""),
    ("duration_zero", "crop_stages.csv", 3, "duration_days", "0"),
    ("ph_range", "crop_requirements.csv", 2, "ph_max", "15"),
    ("ph_order", "crop_requirements.csv", 2, "ph_min", "8"),
    ("alt_order", "crop_requirements.csv", 2, "alt_min", "2000"),
    ("season_order", "crop_requirements.csv", 2, "season_days_min", "200"),
    ("published_no_reviewer", "governorates.csv", 2, "reviewed_by", ""),
    ("published_no_date", "governorates.csv", 2, "reviewed_at", ""),
    ("bad_date", "governorates.csv", 2, "reviewed_at", "01/10/2026"),
    ("name_ar_not_arabic", "crops.csv", 2, "name_ar", "Tomato"),
    ("name_ar_empty", "crops.csv", 2, "name_ar", ""),
    ("name_en_arabic", "crops.csv", 2, "name_en", "طماطم"),
    ("name_en_empty", "crops.csv", 2, "name_en", ""),
    ("source_missing", "crops.csv", 2, "source_id", ""),
    ("stage_seq_gap", "crop_stages.csv", 4, "seq", "5"),
    ("stage_seq_not_from_1", None, None, None, None),
    ("seq_not_int", "crop_stages.csv", 4, "seq", "x"),
    ("kcm_month_high", "crop_kc_monthly.csv", 2, "month", "13"),
    ("kcm_month_zero", "crop_kc_monthly.csv", 2, "month", "0"),
    ("kcm_kc_high", "crop_kc_monthly.csv", 2, "kc", "1.6"),
    ("kcm_kc_missing", "crop_kc_monthly.csv", 2, "kc", ""),
    ("kcm_unknown_crop", "crop_kc_monthly.csv", 2, "crop_id", "ghost"),
    ("kcm_dup_month", "crop_kc_monthly.csv", 3, "month", "1"),
]


@pytest.mark.parametrize("name,file,row,column,value", [c for c in CASES if c[1]], ids=[c[0] for c in CASES if c[1]])
def test_single_defect(tmp_path, name, file, row, column, value):
    d = broken(tmp_path, file, row, column, value)
    i = one_issue(d, file, row, column)
    if name == "unknown_source":
        assert i.message_en == "Unknown source: fao99"
        assert i.message_ar == "المصدر غير موجود: fao99"


def test_dup_requirements_crop(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "crop_requirements.csv"
    lines = p.read_text(encoding="utf-8").splitlines()
    p.write_text("\n".join(lines + [lines[1]]) + "\n", encoding="utf-8")
    one_issue(d, "crop_requirements.csv", 3, "crop_id")


def test_stage_seq_must_start_at_1(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "crop_stages.csv"
    lines = p.read_text(encoding="utf-8").splitlines()
    p.write_text("\n".join(lines[:1] + lines[2:]) + "\n", encoding="utf-8")  # seq 2,3
    one_issue(d, "crop_stages.csv", 2, "seq")


def test_datetime_reviewed_at_accepted(tmp_path):
    d = broken(tmp_path, "governorates.csv", 2, "reviewed_at", "2026-10-01T08:30:00+04:00")
    assert validate_dir(d) == []


def test_reviewed_status_requires_review_fields(tmp_path):
    d = broken(tmp_path, "governorates.csv", 3, "status", "reviewed")
    issues = validate_dir(d)
    assert {(i.row, i.column) for i in issues} == {(3, "reviewed_by"), (3, "reviewed_at")}


def run_cli(path):
    return subprocess.run([sys.executable, "-m", "data.validate", str(path)],
                          cwd=ROOT, capture_output=True, text=True)


def test_cli_exit_codes(tmp_path):
    ok = run_cli(FIX / "valid")
    assert ok.returncode == 0 and ok.stdout.startswith("OK:")
    d = broken(tmp_path, "crops.csv", 2, "source_id", "fao99")
    bad = run_cli(d)
    assert bad.returncode == 1
    assert "المصدر غير موجود: fao99" in bad.stdout and "Unknown source: fao99" in bad.stdout


# --- fix round 1 ---
from decimal import Decimal  # noqa: E402

from data.values import parse_int, parse_num  # noqa: E402


def test_parsers_accept_arabic_digits():
    assert parse_int("١٢") == 12
    assert parse_int("۱۲") == 12
    assert parse_int("-5") == -5
    assert parse_num("٣٫٥") == Decimal("3.5")
    assert parse_num(".5") == Decimal("0.5")
    assert parse_num("7") == Decimal("7")


@pytest.mark.parametrize("s", ["1_000", "+5", "1.", "1.0", "1e3", "", "-", "1,5", "NaN"])
def test_parse_int_rejects(s):
    with pytest.raises(ValueError):
        parse_int(s)


@pytest.mark.parametrize("s", ["1_000", "+5", "1.", "1e3", "", ".", "inf", "1,5"])
def test_parse_num_rejects(s):
    with pytest.raises(ValueError):
        parse_num(s)


def test_arabic_digits_in_csv_ok(tmp_path):
    assert validate_dir(broken(tmp_path, "crop_requirements.csv", 2, "ph_max", "٧٫٥")) == []


def test_float_formatted_int_rejected(tmp_path):
    one_issue(broken(tmp_path, "crop_requirements.csv", 2, "alt_max", "1500.0"), "crop_requirements.csv", 2, "alt_max")


@pytest.mark.parametrize("file,row,col,val", [
    ("crop_requirements.csv", 2, "alt_max", "99999999999"),
    ("crop_stages.csv", 4, "seq", "40000"),
    ("crop_stages.csv", 3, "duration_days", "2147483648"),
])
def test_int_width(tmp_path, file, row, col, val):
    one_issue(broken(tmp_path, file, row, col, val), file, row, col)


def test_non_utf8_file(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    (d / "crops.csv").write_bytes(
        "id,name_ar\nx,طماطم\n".encode("cp1256"))
    i = one_issue(d, "crops.csv", 0, "")
    assert i.message_en == "File must be saved as CSV UTF-8"
    assert i.message_ar == "يجب حفظ الملف بصيغة CSV UTF-8"
    r = run_cli(d)
    assert r.returncode == 1 and "Traceback" not in r.stderr
    assert "File must be saved as CSV UTF-8" in r.stdout


def test_invisible_chars_stripped(tmp_path):
    d = broken(tmp_path, "crops.csv", 2, "name_en", "‎Tomato ​")
    assert validate_dir(d) == []
    assert read_rows(d / "crops.csv")[0]["name_en"] == "Tomato"


def test_duplicate_header(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "governorates.csv"
    p.write_text(p.read_text(encoding="utf-8").replace("name_en", "name_ar", 1), encoding="utf-8")
    assert any(i.column == "name_ar" and i.row == 1 and "Duplicate" in i.message_en for i in validate_dir(d))


def test_extra_cells(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "governorates.csv"
    lines = p.read_text(encoding="utf-8").splitlines()
    lines[2] += ",oops"
    p.write_text("\n".join(lines) + "\n", encoding="utf-8")
    one_issue(d, "governorates.csv", 3, "")


def test_empty_id_no_duplicate_noise(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "governorates.csv"
    lines = p.read_text(encoding="utf-8").splitlines()
    blank = ",x,y,draft,src_b,,,"
    p.write_text("\n".join(lines + [blank.replace("x", "غ").replace("y", "Y"), blank.replace("x", "ف").replace("y", "Z")]) + "\n", encoding="utf-8")
    issues = validate_dir(d)
    assert all("Duplicate" not in i.message_en for i in issues) and len(issues) == 2


# --- final review: Excel trailing columns, unnamed columns, semicolons ---
def _rewrite_lines(d, filename, fn):
    p = d / filename
    lines = p.read_text(encoding="utf-8").splitlines()
    p.write_text("\n".join(fn(lines)) + "\n", encoding="utf-8")


def test_trailing_empty_columns_ignored(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    for f in d.glob("*.csv"):
        _rewrite_lines(d, f.name, lambda ls: [l + ",," for l in ls])
    assert validate_dir(d) == []
    assert read_rows(d / "crops.csv") == read_rows(FIX / "valid" / "crops.csv")


def test_trailing_unnamed_column_with_data(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    _rewrite_lines(d, "governorates.csv", lambda ls: [ls[0] + ",", ls[1] + ",note", *ls[2:]])
    i = one_issue(d, "governorates.csv", 1, "")
    assert i.message_en == "Unnamed column at position 9"
    assert i.message_ar == "عمود بلا اسم في الموضع 9"


def test_unnamed_column_in_middle(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    _rewrite_lines(d, "governorates.csv",
                   lambda ls: [l.replace(",", ",,", 1) for l in ls])
    i = one_issue(d, "governorates.csv", 1, "")
    assert i.message_en == "Unnamed column at position 2"
    assert i.message_ar == "عمود بلا اسم في الموضع 2"


def test_semicolon_delimited_file(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    _rewrite_lines(d, "governorates.csv", lambda ls: [l.replace(",", ";") for l in ls])
    i = one_issue(d, "governorates.csv", 1, "")
    assert i.message_en == "File appears to use semicolons; save as CSV UTF-8 (comma-delimited)"
    assert i.message_ar == "يبدو أن الملف محفوظ بفاصلة منقوطة؛ احفظه بصيغة CSV UTF-8 (فاصلة)"


@pytest.mark.parametrize("url", ["javascript:alert(1)", "www.example.invalid", "ftp://example.invalid/x"])
def test_source_url_must_be_http(tmp_path, url):
    i = one_issue(broken(tmp_path, "sources.csv", 2, "url", url), "sources.csv", 2, "url")
    assert "http" in i.message_en and "http" in i.message_ar


@pytest.mark.parametrize("url", ["", "http://example.invalid", "HTTPS://example.invalid/a"])
def test_source_url_http_ok(tmp_path, url):
    assert validate_dir(broken(tmp_path, "sources.csv", 2, "url", url)) == []


def _with_pests(tmp_path, pest_row, link_row):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    for name, row in (("pests.csv", pest_row), ("crop_pests.csv", link_row)):
        with (d / name).open("a", newline="", encoding="utf-8") as f:
            csv.writer(f).writerow(row)
    return d


CROP = read_rows(FIX / "valid" / "crops.csv")[0]["id"]
SRC = read_rows(FIX / "valid" / "sources.csv")[0]["id"]


def _pest(**kw):
    p = dict(id="aphids", name_ar="المن", name_en="Aphids", scientific_name="", kind="insect", referral="",
             referral_reason_ar="", referral_reason_en="", symptoms_ar="", symptoms_en="", prevention_ar="",
             prevention_en="", status="draft", source_id=SRC, source_page="", reviewed_by="", reviewed_at="")
    p.update(kw)
    return list(p.values())


def _link(**kw):
    c = dict(crop_id=CROP, pest_id="aphids", parts_ar="", parts_en="", active_months="2|3", months_note_ar="",
             months_note_en="", status="draft", source_id=SRC, source_page="", reviewed_by="", reviewed_at="")
    c.update(kw)
    return list(c.values())


def test_pest_library_valid(tmp_path):
    assert validate_dir(_with_pests(tmp_path, _pest(), _link())) == []


@pytest.mark.parametrize("pest,link,file,column", [
    (dict(kind="weed"), {}, "pests.csv", "kind"),
    (dict(referral="ministry"), {}, "pests.csv", "referral_reason_ar"),
    (dict(name_ar="Aphids"), {}, "pests.csv", "name_ar"),
    ({}, dict(active_months="2|13"), "crop_pests.csv", "active_months"),
    ({}, dict(pest_id="ghost"), "crop_pests.csv", "pest_id"),
    ({}, dict(crop_id="ghost"), "crop_pests.csv", "crop_id"),
])
def test_pest_library_errors(tmp_path, pest, link, file, column):
    one_issue(_with_pests(tmp_path, _pest(**pest), _link(**link)), file, 2, column)


# --- planting windows (research merge step 2) ---
@pytest.mark.parametrize("row,column,value", [
    (2, "crop_id", "nope"),
    (2, "region", "atlantis"),
    (2, "start_month", "13"),
    (2, "end_day", "31"),  # November has 30 days
    (3, "start_day", "0"),
])
def test_planting_window_errors(tmp_path, row, column, value):
    d = broken(tmp_path, "crop_planting_windows.csv", row, column, value)
    one_issue(d, "crop_planting_windows.csv", row, column)


def test_planting_window_duplicate(tmp_path):
    d = broken(tmp_path, "crop_planting_windows.csv", 3, "region", "oman")
    d2 = d / "crop_planting_windows.csv"
    rows = d2.read_text(encoding="utf-8").splitlines()
    rows[2] = rows[2].replace(",10,1,", ",9,15,")
    d2.write_text("\n".join(rows) + "\n", encoding="utf-8")
    assert any("Duplicate" in i.message_en for i in validate_dir(d))


# --- crop height for the Kc climate correction (research merge step 3) ---
@pytest.mark.parametrize("lo,hi,column", [
    ("0", "0.6", "crop_height_min_m"),
    ("0.6", "50", "crop_height_max_m"),
    ("0.6", "", "crop_height_max_m"),
    ("2", "1", "crop_height_max_m"),
])
def test_crop_height_errors(tmp_path, lo, hi, column):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "crop_water_params.csv"
    p.write_text(p.read_text(encoding="utf-8") + f"tomato,0.7,1.5,0.4,{lo},{hi},draft,src_a,,,\n", encoding="utf-8")
    one_issue(d, "crop_water_params.csv", 2, column)


def test_crop_height_ok(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "crop_water_params.csv"
    p.write_text(p.read_text(encoding="utf-8") + "tomato,0.7,1.5,0.4,3,5,draft,src_a,,,\n", encoding="utf-8")
    assert validate_dir(d) == []


# --- winter chill (research merge step 4) ---
@pytest.mark.parametrize("column,value", [("crop_id", "nope"), ("chill_hours_min", "5000"), ("chill_hours_min", "-1")])
def test_crop_chill_errors(tmp_path, column, value):
    d = broken(tmp_path, "crop_chill.csv", 2, column, value)
    one_issue(d, "crop_chill.csv", 2, column)


def test_crop_chill_duplicate(tmp_path):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "crop_chill.csv"
    p.write_text(p.read_text(encoding="utf-8") + "tomato,200,,,draft,src_a,,,\n", encoding="utf-8")
    one_issue(d, "crop_chill.csv", 3, "crop_id")


def _with_fertilizer(tmp_path, row):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "fertilizer_products.csv"
    p.write_text(p.read_text(encoding="utf-8") + row + "\n", encoding="utf-8")
    return d


def test_fertilizer_secondary_nutrients_are_valid(tmp_path):
    d = _with_fertilizer(tmp_path, "gypsum,جبس,Gypsum,0,0,0,23,13,,,draft,src_a,,,")
    assert validate_dir(d) == []


@pytest.mark.parametrize("row,column", [
    ("epsom,ملح,Epsom,0,0,0,,13,120,,draft,src_a,,,", "mg_pct"),
    ("chelate,حديد,Chelate,0,0,0,,,,-1,draft,src_a,,,", "fe_pct"),
    ("blank,فارغ,Blank,0,0,0,,,,,draft,src_a,,,", "n_pct"),
])
def test_fertilizer_errors(tmp_path, row, column):
    one_issue(_with_fertilizer(tmp_path, row), "fertilizer_products.csv", 2, column)


def _with_paper(tmp_path, row):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "research_library.csv"
    p.write_text(p.read_text(encoding="utf-8") + row + "\n", encoding="utf-8")
    return d


def test_research_library_row_is_valid(tmp_path):
    d = _with_paper(tmp_path, "p1,Title,A,2020,J,10.1/x,,آفات,tomato,عُمان,yes,ملاحظة,draft,src_a,,,")
    assert validate_dir(d) == []


@pytest.mark.parametrize("row,column", [
    ("p1,Title,,,,,,,nope,,,,draft,src_a,,,", "crop_ids"),
    ("p1,Title,,,,,,,,,maybe,,draft,src_a,,,", "open_access"),
    ("p1,Title,,,,doi:1,,,,,,,draft,src_a,,,", "doi"),
    ("p1,Title,,,,,http://x,,,,,,draft,src_a,,,", "url"),
    ("p1,Title,,1700,,,,,,,,,draft,src_a,,,", "year"),
])
def test_research_library_errors(tmp_path, row, column):
    one_issue(_with_paper(tmp_path, row), "research_library.csv", 2, column)


# --- innovative practices (item 6 of the 18 Dec review) ---
def _with_practice(tmp_path, row):
    d = tmp_path / "set"
    shutil.copytree(FIX / "valid", d)
    p = d / "innovative_practices.csv"
    p.write_text(p.read_text(encoding="utf-8") + row + "\n", encoding="utf-8")
    return d


def test_innovative_practice_row_is_valid(tmp_path):
    d = _with_practice(tmp_path, "x1,rotation,عنوان,Title,ملخص,Summary,,,,,tomato,draft,src_a,,,")
    assert validate_dir(d) == []


@pytest.mark.parametrize("row,column", [
    ("x1,magic,عنوان,Title,ملخص,Summary,,,,,,draft,src_a,,,", "kind"),
    ("x1,rotation,عنوان,Title,ملخص,Summary,,,,,nope,draft,src_a,,,", "crop_ids"),
    ("x1,rotation,,Title,ملخص,Summary,,,,,,draft,src_a,,,", "title_ar"),
])
def test_innovative_practice_errors(tmp_path, row, column):
    one_issue(_with_practice(tmp_path, row), "innovative_practices.csv", 2, column)
