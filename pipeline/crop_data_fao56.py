"""PLAN step 1.3: fill crop water data from FAO-56 Tables 11, 12 and 22.

Reads the verbatim tables (pipeline/fao56_tables.py, data/research/fao56/)
and a hand-made mapping from each app crop to its printed FAO row. Writes:
  data/crop_water_params.csv  root depth and p (Table 22), for every mapped crop
  data/crop_stages.csv        stage lengths (Table 11) and Kc (Table 12), added
                              only for crops that have no stages yet
  docs/reviews/crop_data_gaps.csv  every value left empty, and why

Rules (CLAUDE.md rule 2): every new row is status 'draft' (needs review),
cites its table and printed row, and nothing is filled without a printed
value. A mapping that matches no row or several rows stops the script.

Usage: python3 -m pipeline.crop_data_fao56
"""
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FAO = ROOT / "data" / "research" / "fao56"

# crop_id -> (Table 22 row, Table 12 row, Table 11 crop). A row is
# (crop name as printed, start of the sub-type as printed or "").
# None: FAO-56 has no row for this crop; its values stay empty.
MAP = {
    "tomato": (("Tomato", ""), ("Tomato", ""), "Tomato"),
    "cucumber": (("Cucumber", "Fresh"), ("Cucumber", "Fresh"), "Cucumber"),
    "onion": (("Onions", "dry"), ("Onions", "dry"), "Onion (dry)"),
    "potato": (("Potato", ""), ("Potato", ""), "Potato"),
    "watermelon": (("Watermelon", ""), ("Watermelon", ""), "Water melons"),
    "garlic": (("Garlic", ""), ("Garlic", ""), None),
    "cowpea": (("Green Gram and Cowpeas", ""), ("Green Gram and Cowpeas", ""), "Green gram, cowpeas"),
    "wheat_omani": (("Spring Wheat", ""), ("Spring Wheat", ""), "Barley/Oats/Wheat"),
    "alfalfa": (("Alfalfa", "for hay"), ("Alfalfa Hay", "individual"), "Alfalfa , other cutting cycles"),
    "date_palm": (("Date Palms", ""), ("Date Palms", ""), None),
    "lime_omani": (("Citrus", "70%"), ("Citrus, no ground cover", "70%"), "Citrus"),
    "banana": (("Banana", "1st"), ("Banana", "1st"), "Banana, 1st yr"),
    "eggplant": (("Egg Plant", ""), ("Egg Plant", ""), "Egg plant"),
    "pepper": (("Sweet Peppers", ""), ("Sweet Peppers", ""), "Sweet peppers (bell)"),
    "carrot": (("Carrots", ""), ("Carrots", ""), "Carrots"),
    "muskmelon": (("Sweet Melons", ""), ("Sweet Melons", ""), "Sweet melons"),
    "faba_bean": (("Fababean", "Fresh"), ("Fababean", "Fresh"), "Faba bean, broad bean"),
    "sorghum": (("Sorghum", "grain"), ("Sorghum", "grain"), "Sorghum"),
    "grape": (("Grapes", "Table"), ("Grapes", "Table"), "Grapes"),
    "walnut": (("Walnut Orchard", ""), ("Walnut Orchard", ""), "Walnuts"),
    "egyptian_clover": (("Clover hay", ""), ("Clover hay, Berseem", "averaged"), None),
    "red_beet": (("Beets", ""), ("Beets, table", ""), "Beets, table"),
    "soybean": (("Soybeans", ""), ("Soybeans", ""), "Soybeans"),
    "corn": (("Maize, Field", ""), ("Maize, Field", ""), "Maize (grain)"),
    "pumpkin": (("Pumpkin", ""), ("Pumpkin, Winter Squash", ""), "Pumpkin, Winter squash"),
    "squash": (("Squash", ""), ("Squash, Zucchini", ""), "Squash, Zucchini"),
    "turnip": (("Turnip", ""), ("Turnip (and Rutabaga)", ""), None),
    "rutabaga": (("Turnip", ""), ("Turnip (and Rutabaga)", ""), None),
    "oats": (("Oats", ""), ("Oats", ""), "Barley/Oats/Wheat"),
    "barley": (("Barley", ""), ("Barley", ""), "Barley/Oats/Wheat"),
    "pea": (("Peas", "Dry"), ("Peas", "Dry"), "Peas"),
    "chickpea": (("Chick pea", ""), ("Chick pea", ""), None),
    "lentil": (("Lentil", ""), ("Lentil", ""), "Lentil"),
    "beans": (("Beans, dry", ""), ("Beans, dry", ""), "Beans (dry)"),
    "mint": (("Mint", ""), ("Mint", ""), None),
    "sweet_potato": (("Sweet Potato", ""), ("Sweet Potato", ""), "Sweet potato"),
    "cassava": (("Cassava", "year 1"), ("Cassava", "year 1"), "Cassava: year 1"),
    "rice": (("Rice", ""), ("Rice", ""), "Rice"),
    "bajra": (("Millet", ""), ("Millet", ""), "Millet"),
    "broccoli": (("Broccoli", ""), ("Broccoli", ""), "Broccoli"),
    "lettuce": (("Lettuce", ""), ("Lettuce", ""), "Lettuce"),
    "spinach": (("Spinach", ""), ("Spinach", ""), "Spinach"),
    "celery": (("Celery", ""), ("Celery", ""), "Celery"),
    "radish": (("Radishes", ""), ("Radish", ""), "Radish"),
    "parsnip": (("Parsnip", ""), ("Parsnip", ""), None),
    "artichoke": (("Artichokes", ""), ("Artichokes", ""), "Artichoke"),
    "asparagus": (("Asparagus", ""), ("Asparagus", ""), "Asparagus"),
    "brussels_sprouts": (("Brussel Sprouts", ""), ("Brussel Sprouts", ""), None),
    "cabbage": (("Cabbage", ""), ("Cabbage", ""), "Cabbage"),
    "strawberry": (("Strawberries", ""), ("Strawberries", ""), None),
    "pineapple": (("Pineapple", ""), ("Pineapple", "bare"), "Pineapple"),
    "olive": (("Olives", ""), ("Olives", ""), "Olives"),
    "groundnut": (("Groundnut", ""), ("Groundnut", ""), "Groundnut"),
    "ryegrass": (("Rye Grass hay", ""), ("Rye Grass hay", ""), None),
    "apple": (("Apples", ""), ("Apples, Cherries, Pears", "no ground cover, no frosts"), None),
    "orange": (("Citrus", "70%"), ("Citrus, no ground cover", "70%"), "Citrus"),
    "lemon": (("Citrus", "70%"), ("Citrus, no ground cover", "70%"), "Citrus"),
    "grapefruit": (("Citrus", "70%"), ("Citrus, no ground cover", "70%"), "Citrus"),
}

# When Table 11 prints several planting dates and regions for a crop, take
# the first row in this order of climates nearest Oman's. NEEDS OWNER REVIEW.
REGION_ORDER = ["Arid Region", "Arid climate", "(Semi) Arid", "Arid", "Calif. Desert", "Mediterranean"]


def _read(name):
    with open(FAO / f"{name}.csv", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def _one(rows, crop, sub, table, cid):
    hits = [r for r in rows if r["crop"].startswith(crop) and (not sub or r.get("subtype", "").startswith(sub))]
    if len(hits) != 1:
        found = [(r["crop"], r.get("subtype", "")) for r in hits]
        raise SystemExit(f"{cid}: {table} row {crop!r}/{sub!r} matched {len(hits)} rows: {found}")
    return hits[0]


def _t11(rows, crop):
    hits = [r for r in rows if r["crop"] == crop and r["l_ini"] and r["l_dev"] and r["l_mid"] and r["l_late"]]
    for region in REGION_ORDER:
        for r in hits:
            if region.lower() in r["region"].lower():
                return r
    return hits[0] if hits else None


def main():
    t11, t12, t22 = _read("table11"), _read("table12"), _read("table22")
    crops = {r["id"]: r for r in csv.DictReader(open(ROOT / "data" / "crops.csv", encoding="utf-8"))}
    stages_path = ROOT / "data" / "crop_stages.csv"
    with open(stages_path, encoding="utf-8") as f:
        stage_rows = list(csv.DictReader(f))
        stage_fields = list(stage_rows[0])
    have_stages = {r["crop_id"] for r in stage_rows}
    have_monthly = {r["crop_id"] for r in csv.DictReader(open(ROOT / "data" / "crop_kc_monthly.csv", encoding="utf-8"))}

    water, new_stages, gaps = [], [], []
    for cid in crops:
        m = MAP.get(cid)
        if m is None:
            gaps.append((cid, "root depth, p, stages, Kc", "no matching row in FAO-56 Tables 11, 12 or 22"))
            continue
        (c22, s22), (c12, s12), c11 = m
        r22 = _one(t22, c22, s22, "Table 22", cid)
        if r22["root_depth_min_m"] and r22["p"]:
            sub = f" - {r22['subtype']}" if r22["subtype"] else ""
            water.append(dict(crop_id=cid, root_depth_min_m=r22["root_depth_min_m"], root_depth_max_m=r22["root_depth_max_m"],
                              depletion_p=r22["p"], status="draft", source_id="fao56",
                              source_page=f"Table 22: {r22['crop']}{sub} (Zr {r22['printed_root_depth']} m, p {r22['p']})",
                              reviewed_by="", reviewed_at=""))
        else:
            gaps.append((cid, "root depth, p", f"Table 22 row {r22['crop']} prints no value"))

        if cid in have_stages:
            continue
        if cid in have_monthly:
            continue  # perennial already described by monthly Kc
        r12 = _one(t12, c12, s12, "Table 12", cid)
        r11 = _t11(t11, c11) if c11 else None
        missing = []
        if r11 is None:
            missing.append("stage lengths (no Table 11 row)")
        for k in ("kc_ini", "kc_mid", "kc_end"):
            if not r12[k]:
                missing.append(f"{k} (Table 12 prints {r12.get('printed_' + k, '') or 'nothing'})")
        if missing:
            gaps.append((cid, "stages and Kc", "; ".join(missing)))
            continue
        sub12 = f" - {r12['subtype']}" if r12["subtype"] else ""
        where = f"Table 11: {r11['crop']}, {r11['plant_date']}, {r11['region']}; Table 12: {r12['crop']}{sub12}"
        kc = {"initial": r12["kc_ini"], "development": r12["kc_mid"], "mid": r12["kc_mid"], "late": r12["kc_end"]}
        label = {"initial": "Kc ini", "development": "Kc mid (end of development)", "mid": "Kc mid", "late": "Kc end"}
        days = {"initial": r11["l_ini"], "development": r11["l_dev"], "mid": r11["l_mid"], "late": r11["l_late"]}
        if r12["kc_ini_from"] == "group":
            label["initial"] = "Kc ini, from the group heading row"
        for seq, st in enumerate(("initial", "development", "mid", "late"), start=1):
            new_stages.append(dict(crop_id=cid, seq=seq, stage=st, duration_days=days[st], kc=kc[st], status="draft",
                                   source_id="fao56", source_page=f"{where} ({label[st]})", reviewed_by="", reviewed_at=""))

    # chill hours and soil depth: no source in the project yet; Oman planting
    # seasons: no published Omani crop calendar in the project yet.
    for cid in crops:
        gaps.append((cid, "planting seasons in Oman", "no Omani crop calendar among the project's sources yet"))

    with open(ROOT / "data" / "crop_water_params.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["crop_id", "root_depth_min_m", "root_depth_max_m", "depletion_p", "status",
                                          "source_id", "source_page", "reviewed_by", "reviewed_at"], lineterminator="\n")
        w.writeheader()
        w.writerows(water)
    with open(stages_path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=stage_fields, lineterminator="\n")
        w.writeheader()
        w.writerows(stage_rows + new_stages)
    (ROOT / "docs" / "reviews").mkdir(parents=True, exist_ok=True)
    with open(ROOT / "docs" / "reviews" / "crop_data_gaps.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["crop_id", "missing", "why"])
        w.writerows(gaps)
    print(f"water params: {len(water)} crops; new stages: {len(new_stages) // 4} crops; gap rows: {len(gaps)}")


if __name__ == "__main__":
    main()
