"""Build the app's offline knowledge snapshot from CSV (not DB).
Usage: python -m data.export_snapshot data/ [--out app/assets/seed/knowledge.json]
"""
import argparse
import json
import sys
from datetime import datetime, timezone
from decimal import Decimal
from pathlib import Path

from .typed import load_all

DEFAULT_OUT = Path("app/assets/seed/knowledge.json")


def _plain(v):
    if isinstance(v, Decimal):
        return int(v) if v == v.to_integral_value() else float(v)
    return v


def _row(r: dict, drop: str | None = None) -> dict:
    return {k: _plain(v) for k, v in r.items() if k != drop}


def build_snapshot(path: Path, now: str | None = None) -> dict:
    """All rows regardless of status (the app filters). Raises ValueError if invalid."""
    d = load_all(Path(path))
    reqs = {r["crop_id"]: _row(r, "crop_id") for r in d["crop_requirements"]}
    stages: dict[str, list] = {}
    for s in sorted(d["crop_stages"], key=lambda s: s["seq"]):
        stages.setdefault(s["crop_id"], []).append(_row(s, "crop_id"))
    kc_monthly: dict[str, list] = {}
    for m in sorted(d["crop_kc_monthly"], key=lambda m: m["month"]):
        kc_monthly.setdefault(m["crop_id"], []).append(_row(m, "crop_id"))
    water = {r["crop_id"]: _row(r, "crop_id") for r in d.get("crop_water_params", [])}
    chill = {r["crop_id"]: _row(r, "crop_id") for r in d.get("crop_chill", [])}
    trials = {r["crop_id"]: _row(r, "crop_id") for r in d.get("crop_field_trials", [])}
    uptake = {r["crop_id"]: _row(r, "crop_id") for r in d.get("crop_nutrient_uptake", [])}
    production: dict[str, list] = {}
    for r in sorted(d.get("omani_crop_production", []), key=lambda r: r["year"]):
        production.setdefault(r["crop_id"], []).append(_row(r, "crop_id"))
    tree_rates: dict[str, list] = {}
    for r in sorted(d.get("tree_nutrient_rates", []), key=lambda r: r["age_from_years"]):
        tree_rates.setdefault(r["crop_id"], []).append(_row(r, "crop_id"))
    crop_pests: dict[str, list] = {}
    for r in sorted(d.get("crop_pests", []), key=lambda r: r["pest_id"]):
        crop_pests.setdefault(r["crop_id"], []).append(_row(r, "crop_id"))
    windows: dict[str, list] = {}
    for r in sorted(d.get("crop_planting_windows", []), key=lambda r: (r["region"], r["start_month"], r["start_day"])):
        windows.setdefault(r["crop_id"], []).append(_row(r, "crop_id"))
    crops = [{**_row(c), "requirements": reqs.get(c["id"]), "stages": stages.get(c["id"], []),
              "kc_monthly": kc_monthly.get(c["id"], []), "water": water.get(c["id"]),
              "field_trial": trials.get(c["id"]), "nutrient_uptake": uptake.get(c["id"]),
              "tree_rates": tree_rates.get(c["id"], []), "omani_production": production.get(c["id"], []),
              "pests": crop_pests.get(c["id"], []), "planting_windows": windows.get(c["id"], []),
              "chill": chill.get(c["id"])}
             for c in d["crops"]]
    return {
        "schema_version": 1,
        "generated_at": now or datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "sources": [_row(r) for r in d["sources"]],
        "governorates": [_row(r) for r in d["governorates"]],
        "wilayats": [_row(r) for r in d["wilayats"]],
        "crops": crops,
        "banned_pesticides": [_row(r) for r in d.get("banned_pesticides", [])],
        "fertilizer_products": [_row(r) for r in d.get("fertilizer_products", [])],
        "soil_test_classes": [_row(r) for r in d.get("soil_test_classes", [])],
        "nutrient_recovery": [_row(r) for r in d.get("nutrient_recovery", [])],
        "pests": [_row(r) for r in d.get("pests", [])],
        "research_library": [_row(r) for r in d.get("research_library", [])],
        "innovative_practices": [_row(r) for r in d.get("innovative_practices", [])],
    }


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("path", type=Path)
    ap.add_argument("--out", type=Path, default=DEFAULT_OUT)
    a = ap.parse_args(argv)
    try:
        snap = build_snapshot(a.path)
    except ValueError as e:
        print(e, file=sys.stderr)
        return 1
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text(json.dumps(snap, ensure_ascii=False, sort_keys=True, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {a.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
