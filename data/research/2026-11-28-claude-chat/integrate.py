"""Integration steps 2-3 of README.md: add the high-suitability crops to data/crops.csv and
data/crop_requirements.csv as `draft`.

    python3 -I data/research/2026-11-28-claude-chat/integrate.py <path to EcoCrop_DB.csv> [--write]

Selection: overall class "عالية" (score >= 75 in at least one zone) in oman_crop_suitability.csv,
joined to crop_list_world.csv on (Arabic name, scientific name). Skipped, each with a reason in the
printed report: crops already in crops.csv (same species), a second row of the same species (the
seed or by-product row of a crop already selected), and crops whose research category has no value
in the schema's CATEGORIES (fibre, annual oilseeds, sugar, beverages, tobacco, rubber, other) — those
wait for the owner's decision on a new category.

Requirements follow data/SOURCES_NOTES.md exactly (TMIN/TOPMN/TOPMX/TMAX, PHMIN/PHMAX absolute,
TEXTR light/medium/heavy -> sand/loam/clay, ALTMX, GMIN/GMAX with 0 = empty; lifecycle from
LIFO/LISPA). The EcoCrop record is the one the research package scored: the crop's own species, or
the related species/synonym named in its note ("قُيّم بمعاملات نوع قريب أو مرادف: ...").
"""
import csv
import re
import sys
from pathlib import Path

HERE = Path(__file__).parent
DATA = HERE.parents[1]
PKG = "data/research/2026-11-28-claude-chat"

CATEGORY = {
    "خضروات وبطيخ": "vegetable",
    "جذور ودرنات نشوية": "vegetable",
    "فواكه ومكسرات": "fruit",
    "أعلاف ومراعي": "forage",
    "حبوب": "cereal",
    "بقوليات": "legume",
    "بهارات وتوابل": "medicinal_aromatic",
    "طبية وعطرية ومبيدة": "medicinal_aromatic",
    "زهور وزينة": "ornamental",
}
# Oil crops: only those that already fit a schema category.
OIL_BY_SUBGROUP = {"فول سوداني": "legume", "فول الصويا": "legume"}
OIL_TREES = {"زيتون": "fruit", "أرغان": "tree", "جوجوبا": "tree", "نخيل الزيت": "tree"}
# Misspelt or outdated names in the FAO list -> the EcoCrop name.
ALIASES = {
    "Lopmoea batatas": "Ipomoea batatas",
    "Solamum tuberosum": "Solanum tuberosum",
    "Salvia rosmarinus": "Rosmarinus officinalis",
    "Ziziphus mauritianus Lamk.": "Ziziphus mauritiana",
    "Conocarpus erctus L.": "Conocarpus erectus",
    "Sorghum bicolour": "Sorghum bicolor",
}
# Rows the FAO list names only by genus: the cultivated species, chosen here (a review item).
GENUS_CHOICE = {
    "قرع علفي": "Cucurbita maxima",
    "قرع عسلي": "Cucurbita moschata",
    "كوسة (قرع صيفي)": "Cucurbita pepo",
    "يقطين (قرع)": "Lagenaria siceraria",
    "فلفل جاف": "Capsicum annuum",
    "فلفل حار جاف": "Capsicum annuum",
    "فلفل حار طازج": "Capsicum annuum",
    "شوفان (علف)": "Avena sativa",
    "شوفان (حبوب)": "Avena sativa",
    "ترمس": "Lupinus albus",
    "فاصوليا خضراء": "Phaseolus vulgaris",
    "توت (ثمار)": "Morus alba",
    "قلقاس (إيدو)": "Xanthosoma sagittifolium",
    "يام": "Dioscorea alata",
    "دخن ياباني": "Echinochloa frumentacea",
}
# When several rows are one species, the name to keep (Omani usage first).
PREFER = {"نارنج (برتقال مر)", "فول الصويا", "ذرة صفراء (حبوب)", "دخن لؤلؤي (باجرا)", "شمندر أحمر"}
CAT_ORDER = ["vegetable", "fruit", "cereal", "legume", "medicinal_aromatic", "ornamental", "forage", "tree"]
PROXY = re.compile(r"قُيّم بمعاملات نوع قريب أو مرادف:\s*([^؛;]+)")


def read(path, encoding="utf-8"):
    with open(path, encoding=encoding, newline="") as f:
        return list(csv.DictReader(f))


def species(name):
    """Genus + epithet, lower case: 'Lolium perenne L.' -> 'lolium perenne'."""
    w = re.sub(r"[^A-Za-z× .-]", " ", name).split()
    w = [x for x in w if x != "×"]
    return " ".join(w[:2]).lower().rstrip(".")


def slug(en):
    """'Corn for cereals' -> 'corn'; "Christ's thorn jujube" -> 'christs_thorn_jujube'."""
    s = re.sub(r"\(.*?\)", "", en).lower().replace("'", "")
    s = re.split(r"\s*,?\s+(?:for|used)\s+", s)[0]
    if "," in s:  # 'Potato, sweet' -> 'sweet potato'; 'Beans, edible' -> 'beans'
        head, tail = (x.strip() for x in s.split(",", 1))
        s = head if tail.split()[0] in ("edible", "common", "all", "other") else f"{tail} {head}"
    s = re.sub(r"\b(seeds?|dry|green|edible)\b", " ", s) if len(s.split()) > 1 else s
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


def ecocrop_index(path):
    rows = read(path, encoding="latin-1")  # EcoCrop_DB.csv is not UTF-8
    by_sp = {}
    for r in rows:
        by_sp.setdefault(species(r["ScientificName"]), r)
        for syn in (r.get("SYNO") or "").split(","):
            if syn.strip():
                by_sp.setdefault(species(syn), r)
    return rows, by_sp


def match(name, rows, by_sp):
    """Exact name first (keeps varieties such as 'Brassica oleracea L.v capi.'), then species."""
    n = name.strip().lower()
    for r in rows:
        full = f"{r['ScientificName']} {r['AUTH']}".strip().lower()
        if n in (r["ScientificName"].lower(), full) or full.startswith(n.rstrip(".")):
            return r
    return by_sp.get(species(name))


def num(v):
    v = (v or "").strip()
    if v in ("", "NA"):
        return ""
    f = float(v)
    return str(int(f)) if f == int(f) else str(f)


def textures(textr):
    out = []
    for t, s in (("light", "sand"), ("medium", "loam"), ("heavy", "clay")):
        if t in (textr or "").lower():
            out.append(s)
    return "|".join(out)


def lifecycle(r):
    if "tree" in (r["LIFO"] or "").lower():
        return "tree"
    lispa = (r["LISPA"] or "").strip().lower()
    return lispa if lispa in ("annual", "perennial") else ""


def main(argv):
    eco_path = argv[1]
    write = "--write" in argv
    suit = read(HERE / "oman_crop_suitability.csv")
    world = {(r["الاسم العربي"], r["الاسم العلمي"]): r for r in read(HERE / "crop_list_world.csv")}
    crops = read(DATA / "crops.csv")
    reqs = read(DATA / "crop_requirements.csv")
    rows, by_sp = ecocrop_index(eco_path)

    have_sp = {species(c["scientific_name"]) for c in crops if c["scientific_name"]}
    have_ar = {c["name_ar"].strip() for c in crops}
    have_codes = set(re.findall(r"EcoPortCode (\d+)", " ".join(r["source_page"] for r in reqs)))
    have_ids = {c["id"] for c in crops}
    new_crops, new_reqs, skipped = [], [], []

    # 1. Eligible rows with their EcoCrop record.
    picked = []
    for s in suit:
        if s["الملاءمة العامة"] != "عالية":
            continue
        ar, sci = s["الاسم العربي"], s["الاسم العلمي"]
        w = world[(ar, sci)]
        cat_ar, sub = s["الفئة"], w["المجموعة الفرعية"]
        cat = CATEGORY.get(cat_ar) or OIL_BY_SUBGROUP.get(sub) or OIL_TREES.get(ar)
        if not cat:
            skipped.append((ar, f"no schema category for «{cat_ar}» (owner decision)"))
            continue
        if sci.startswith("Papaver somniferum"):
            skipped.append((ar, "opium poppy: cultivation is prohibited in Oman"))
            continue
        note = s["ملاحظات"]
        pm = PROXY.search(note)
        how = "own"
        if pm:
            eco_name, how = pm.group(1).strip(), "proxy"
        elif ar in GENUS_CHOICE:
            eco_name, how = GENUS_CHOICE[ar], "genus"
        else:
            eco_name = sci.split(";")[0].strip()
            alias = {species(k): v for k, v in ALIASES.items()}.get(species(eco_name))
            if alias:
                eco_name, how = alias, "alias"
        fixed = {species(k): v for k, v in ALIASES.items()}.get(species(eco_name))
        if fixed and how == "proxy":
            eco_name = fixed
        eco = match(eco_name, rows, by_sp)
        if eco is None:
            skipped.append((ar, f"no EcoCrop record for {eco_name} in the OpenCLIM copy"))
            continue
        code = eco["EcoPortCode"]
        if ar.strip() in have_ar or species(eco_name) in have_sp or species(sci.split(";")[0]) in have_sp \
                or (how != "proxy" and code in have_codes):
            skipped.append((ar, "already in crops.csv"))
            continue
        picked.append(dict(s=s, w=w, ar=ar, sci=sci, cat=cat, eco=eco, eco_name=eco_name, how=how, note=note))

    # 2. One crop per species: rows sharing an EcoCrop record (not proxies) merge their categories.
    groups = {}
    for p in picked:
        key = p["eco"]["EcoPortCode"] if p["how"] != "proxy" else f"proxy:{p['eco']['EcoPortCode']}:{p['sci']}"
        groups.setdefault(key, []).append(p)
    for key, g in groups.items():
        def rank(p):
            return (p["ar"] not in PREFER, "(" in p["ar"], CAT_ORDER.index(p["cat"]), len(p["ar"]))
        g.sort(key=rank)
        p, others = g[0], g[1:]
        for o in others:
            skipped.append((o["ar"], f"merged into «{p['ar']}» (same species)"))
        cats = sorted({x["cat"] for x in g}, key=CAT_ORDER.index)
        s, w, ar, sci, eco, note = p["s"], p["w"], p["ar"], p["sci"], p["eco"], p["note"]
        code = eco["EcoPortCode"]
        base = slug(w["الاسم الإنجليزي"]) or slug(eco["ScientificName"])
        if cats == ["forage"] and "for fodder" in w["الاسم الإنجليزي"].lower():
            base += "_fodder"
        cid, k = base, 2
        while cid in have_ids:
            cid, k = f"{base}_{k}", k + 1
        have_ids.add(cid)
        sub = w["المجموعة الفرعية"]
        zones = s["النطاقات عالية الملاءمة (≥75)"]
        page = (f"{PKG}/crop_list_world.csv: ICC {w['رمز ICC'] or '—'}"
                f"{', sub-group ' + sub if sub else ''}; Arabic/English names and category from the research "
                f"package; temperature suitability ≥75 (best {s['أعلى درجة']} in {s['أفضل نطاق']}; zones: {zones})")
        if others:
            page += "; also covers: " + "، ".join(o["ar"] for o in others)
        sci_out = eco["ScientificName"] if p["how"] in ("genus", "alias") else sci.split(";")[0].strip()
        notes_ar = note if note and p["how"] != "proxy" and not note.startswith("قُيّم على مدار") else ""
        new_crops.append({
            "id": cid, "name_ar": ar, "name_en": w["الاسم الإنجليزي"], "scientific_name": sci_out,
            "categories": "|".join(cats), "lifecycle": lifecycle(eco), "notes_ar": notes_ar, "notes_en": "",
            "status": "draft", "source_id": "fao_wca2010", "source_page": page,
            "reviewed_by": "", "reviewed_at": "",
        })
        g0, g1 = num(eco["GMIN"]), num(eco["GMAX"])
        if g0 == "0" and g1 == "0":
            g0 = g1 = ""
        rpage = (f"EcoCrop EcoPortCode {code} ({eco['ScientificName']}): TMIN/TOPMN/TOPMX/TMAX, PHMIN/PHMAX, "
                 f"TEXTR, ALTMX, GMIN/GMAX")
        rpage += {
            "proxy": f"; parameters of a related species or synonym ({p['eco_name']}), as scored in {PKG}",
            "genus": f"; the FAO list names only the genus ({sci}): species chosen in integrate.py, review item",
            "alias": f"; FAO list spelling {sci} matched to the EcoCrop name",
            "own": "",
        }[p["how"]]
        new_reqs.append({
            "crop_id": cid, "t_min": num(eco["TMIN"]), "t_opt_low": num(eco["TOPMN"]),
            "t_opt_high": num(eco["TOPMX"]), "t_max": num(eco["TMAX"]), "chill_hours_min": "",
            "ece_threshold": "", "ece_slope": "", "ph_min": num(eco["PHMIN"]), "ph_max": num(eco["PHMAX"]),
            "textures": textures(eco["TEXTR"]), "alt_min": "", "alt_max": num(eco["ALTMX"]),
            "season_days_min": g0, "season_days_max": g1,
            "status": "draft", "source_id": "ecocrop_openclim", "source_page": rpage,
            "reviewed_by": "", "reviewed_at": "",
        })

    print(f"selected {len(new_crops)} crops; skipped {len(skipped)}")
    for ar, why in skipped:
        print(f"  skip {ar}: {why}")
    if write:
        for path, old, new in ((DATA / "crops.csv", crops, new_crops),
                               (DATA / "crop_requirements.csv", reqs, new_reqs)):
            with open(path, encoding="utf-8", newline="") as f:
                header = next(csv.reader(f))
            with open(path, "w", encoding="utf-8", newline="") as f:
                wr = csv.DictWriter(f, fieldnames=header, lineterminator="\n")
                wr.writeheader()
                wr.writerows(old + new)
        print("written")
    return new_crops, new_reqs, skipped


if __name__ == "__main__":
    main(sys.argv)
