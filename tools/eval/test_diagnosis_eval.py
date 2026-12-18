"""Offline tests for the diagnosis comparison tool (no network, no spending)."""
import csv
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import diagnosis_eval as de  # noqa: E402

PESTS, LIBRARY = de.load_library()
CROPS = {r["id"] for r in csv.DictReader(open(de.ROOT / "data" / "crops.csv", encoding="utf-8"))}


def test_label_map_points_at_the_library():
    for m in de.load_label_map():
        assert m["crop_id"] in CROPS, m
        if m["expected"] not in ("healthy", "unknown"):
            assert m["expected"] in LIBRARY.get(m["crop_id"], []), m  # a pest the model may choose
        else:
            assert m["expected"] in ("healthy", "unknown")


def test_out_of_library_labels_are_really_out():
    # Septoria, leaf mould and grape black rot must not sneak into the library unnoticed.
    names = " ".join(PESTS[p]["name_en"].lower() for p in LIBRARY["tomato"] + LIBRARY["grape"])
    for word in ("septoria", "leaf mould", "leaf mold", "black rot"):
        assert word not in names


def test_manifest_is_reproducible_and_capped(tmp_path):
    for label in ("A", "B"):
        d = tmp_path / "plantdoc" / "train" / label
        d.mkdir(parents=True)
        for i in range(5):
            (d / f"{i}.jpg").write_bytes(b"x")
        (d / "notes.txt").write_text("x")
    m = [{"dataset": "plantdoc", "label": "A", "crop_id": "tomato", "expected": "early_blight"},
         {"dataset": "plantdoc", "label": "B", "crop_id": "tomato", "expected": "healthy"}]
    one = de.build_manifest(m, 3, images=tmp_path)
    assert one == de.build_manifest(m, 3, images=tmp_path)
    assert len(one) == 6 and all(r["image"].endswith(".jpg") for r in one)
    assert {r["expected"] for r in one} == {"early_blight", "healthy"}


def _r(crop, expected, *cands, **extra):
    return {"crop_id": crop, "expected": expected, "image": "x",
            "candidates": [{"pest_id": p, "confidence": c} for p, c in cands], **extra}


def test_score_counts_accuracy_and_confident_mistakes():
    results = [
        _r("tomato", "late_blight", ("late_blight", 0.9)),
        _r("tomato", "late_blight", ("early_blight", 0.9), ("late_blight", 0.1)),  # confidently wrong
        _r("tomato", "early_blight", ("early_blight", 0.5)),  # right but not confident
        _r("tomato", "healthy", ("healthy", 0.8)),
        _r("tomato", "unknown", ("unknown", 0.6)),  # Septoria: correctly unknown
        _r("tomato", "unknown", ("early_blight", 0.75), ("unknown", 0.2)),  # invented a library pest
        {"crop_id": "tomato", "expected": "late_blight", "image": "y", "error": "refusal"},
    ]
    t = de.score(results, PESTS)["crops"]["tomato"]
    assert (t["in_library"], t["in_library_right"]) == (3, 2)
    assert abs(t["accuracy"] - 2 / 3) < 1e-9 and not t["meets_85"]
    assert (t["healthy"], t["healthy_right"], t["out_of_library"], t["said_unknown"]) == (1, 1, 2, 1)
    assert t["confident_wrong"] == 2 and t["errors"] == 1


def test_a_missed_quarantine_pest_fails_the_gate_even_when_accurate():
    ministry = next(p for p in LIBRARY["date_palm"] if PESTS[p].get("referral") == "ministry")
    other = next(p for p in LIBRARY["date_palm"] if p != ministry)
    results = [_r("date_palm", other, (other, 0.95)) for _ in range(19)]
    results.append(_r("date_palm", ministry, (ministry, 0.25), (other, 0.7)))  # below the 30% floor
    p = de.score(results, PESTS)["crops"]["date_palm"]
    assert p["accuracy"] == 0.95 and p["quarantine_missed"] == 1 and not p["meets_85"]


def test_confidences_are_clamped_and_sorted():
    assert de.top([{"pest_id": "a", "confidence": 0.3}, {"pest_id": "b", "confidence": 1.7}]) == ("b", 1.0, 0.7)
    assert de.top([]) == (None, 0.0, 0.0)


def test_run_without_spend_sends_nothing(tmp_path, capsys):
    class Boom:
        def __getattr__(self, name):
            raise AssertionError("no request may be made without --spend")

    rows = [{"image": f"i{i}", "crop_id": "tomato", "expected": "healthy", "label": "L", "dataset": "plantdoc"} for i in range(4)]
    out = tmp_path / "r.jsonl"
    out.write_text(json.dumps({**rows[0], "candidates": []}) + "\n", encoding="utf-8")
    assert de.run(rows, out, spend=False, client=Boom()) == 0
    said = capsys.readouterr().out
    assert "3 images to ask (1 already done)" in said and "Nothing sent" in said
