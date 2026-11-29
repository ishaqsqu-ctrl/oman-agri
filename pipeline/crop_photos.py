"""Real photographs for each published crop and its life cycle.

Source: iNaturalist observations (https://www.inaturalist.org), which carry a
licence per photo and community "Plant Phenology" annotations: flowering,
fruiting, or no evidence of flowering. Those annotations put each photo in a
life-cycle stage on evidence, not guesswork. Only CC0, CC BY and CC BY-SA
photos are used; author and licence are kept for the credits.

Step 1 (search):   python3 -m pipeline.crop_photos search OUT.json
    For every crop, query Wikimedia Commons for a main photo and one photo
    per life-cycle stage, keeping only freely licensed bitmaps (CC0, PD,
    CC BY, CC BY-SA) and dropping drawings, herbarium sheets and maps.
    Writes the top candidates per slot with author, licence and source.
Step 2 (download): python3 -m pipeline.crop_photos fetch OUT.json PICKS.json RAW_DIR
    Downloads the chosen candidate per slot (800 px previews).
Step 3 (build):    python3 -m pipeline.crop_photos build PICKS.json RAW_DIR
    Writes app/assets/crops/<crop>_<slot>.jpg and data/crop_photo_credits.csv.

Slots: main, seedling, vegetative, flowering, harvest.
"""
import csv
import json
import re
import subprocess
import sys
import time
import urllib.parse
from pathlib import Path

UA = "OmanAgriApp/1.0 (image licensing lookup)"
ROOT = Path(__file__).resolve().parent.parent
SLOTS = ["main", "seedling", "vegetative", "flowering", "harvest"]

# crop id -> (scientific name, common name, kind). kind picks the stage wording.
CROPS = {
    "tomato": ("Solanum lycopersicum", "tomato", "fruiting"),
    "cucumber": ("Cucumis sativus", "cucumber", "fruiting"),
    "onion": ("Allium cepa", "onion", "bulb"),
    "potato": ("Solanum tuberosum", "potato", "tuber"),
    "watermelon": ("Citrullus lanatus", "watermelon", "fruiting"),
    "garlic": ("Allium sativum", "garlic", "bulb"),
    "cowpea": ("Vigna unguiculata", "cowpea", "fruiting"),
    "wheat_omani": ("Triticum aestivum", "wheat", "grain"),
    "alfalfa": ("Medicago sativa", "alfalfa", "forage"),
    "date_palm": ("Phoenix dactylifera", "date palm", "tree"),
    "lime_omani": ("Citrus aurantiifolia", "key lime", "tree"),
    "banana": ("Musa", "banana", "tree"),
    "pomegranate": ("Punica granatum", "pomegranate", "tree"),
    "turmeric": ("Curcuma longa", "turmeric", "tuber"),
    "damask_rose": ("Rosa damascena", "damask rose", "flower"),
    "okra": ("Abelmoschus esculentus", "okra", "fruiting"),
    "eggplant": ("Solanum melongena", "eggplant", "fruiting"),
    "pepper": ("Capsicum annuum", "pepper", "fruiting"),
    "carrot": ("Daucus carota sativus", "carrot", "root"),
    "muskmelon": ("Cucumis melo", "melon", "fruiting"),
    "faba_bean": ("Vicia faba", "broad bean", "fruiting"),
    "fenugreek": ("Trigonella foenum-graecum", "fenugreek", "fruiting"),
    "sorghum": ("Sorghum bicolor", "sorghum", "grain"),
    "rhodes_grass": ("Chloris gayana", "rhodes grass", "forage"),
    "mango": ("Mangifera indica", "mango", "tree"),
    "coconut": ("Cocos nucifera", "coconut", "tree"),
    "papaya": ("Carica papaya", "papaya", "tree"),
    "grape": ("Vitis vinifera", "grape", "vine"),
    "walnut": ("Juglans regia", "walnut", "tree"),
    "frankincense": ("Boswellia sacra", "frankincense", "tree"),
    "henna": ("Lawsonia inermis", "henna", "tree"),
    "bougainvillea": ("Bougainvillea glabra", "bougainvillea", "flower"),
}

# What each stage looks like, per kind of crop: (search words for each slot).
STAGE_WORDS = {
    "fruiting": {"main": "{c} fruit", "seedling": "{s} seedling", "vegetative": "{c} plant field",
                 "flowering": "{s} flower", "harvest": "{c} harvest"},
    "bulb": {"main": "{c} bulbs", "seedling": "{c} seedlings", "vegetative": "{c} field",
             "flowering": "{s} flower", "harvest": "{c} harvest"},
    "tuber": {"main": "{c}", "seedling": "{c} sprout", "vegetative": "{c} plants field",
              "flowering": "{s} flower", "harvest": "{c} harvest"},
    "root": {"main": "{c}s", "seedling": "{c} seedlings", "vegetative": "{c} field",
             "flowering": "{s} flower", "harvest": "{c} harvest"},
    "grain": {"main": "{c} field", "seedling": "{c} seedlings", "vegetative": "{c} young plants",
              "flowering": "{c} flowering", "harvest": "{c} harvest"},
    "forage": {"main": "{c} field", "seedling": "{s} seedling", "vegetative": "{c} plants",
               "flowering": "{s} flower", "harvest": "{c} hay"},
    "tree": {"main": "{c} tree fruit", "seedling": "{s} seedling", "vegetative": "{c} tree",
             "flowering": "{s} flowers", "harvest": "{c} fruit"},
    "vine": {"main": "{c}s vineyard", "seedling": "{s} budburst", "vegetative": "vineyard leaves",
             "flowering": "{s} flowers", "harvest": "{c} harvest"},
    "flower": {"main": "{c}", "seedling": "{c} cutting", "vegetative": "{c} shrub",
               "flowering": "{s} flower", "harvest": "{c} flowers"},
}

BAD = re.compile(r"(?i)drawing|illustrat|herbar|k[oö]hler|stamp|\bmap\b|logo|specimen|botanical|diagram|"
                 r"plate|lithograph|engraving|painting|\.svg|\.png|\.tif|\.gif|seeds? packet|dish|recipe|salad|"
                 r"soup|curry|cooked|fried|sauce|market price")


def _get(url):
    # Commons throttles anonymous API clients hard: back off generously.
    for wait in (0, 60, 120, 240):
        time.sleep(wait)
        r = subprocess.run(["curl", "-s", "--max-time", "60", "-A", UA, url], capture_output=True, text=True).stdout
        if r.startswith("{"):
            return json.loads(r)
    return {}


def _strip(html):
    return re.sub(r"\s+", " ", re.sub("<[^>]+>", "", html or "")).strip()


# Words in a file name that say which stage a photograph shows.
SLOT_WORDS = {
    "seedling": r"seedling|sprout|germinat|young plant|nursery|cotyledon|plantlet|sapling|transplant",
    "flowering": r"flower|blossom|bloom|inflorescence|anthesis|panicle|tassel|spike",
    "harvest": r"harvest|ripe|fruits?\b|bulbs|tubers|market|crop\b|pods|grain|dates|bunch|hay",
    "vegetative": r"field|plants?\b|plantation|orchard|vineyard|farm|leaves|foliage|growing|garden|tree|shrub",
}


def search(out):
    """Two broad searches per crop (Latin name, common name), up to 50 results
    each; photographs are sorted into stages by the words in their titles."""
    found = json.load(open(out)) if Path(out).exists() else {}
    for cid, (sci, common, kind) in CROPS.items():
        if cid in found and found[cid]["pool"]:
            continue
        pool, seen = [], set()
        for q in (sci, f"{common} plant", f"{common} {'fruit' if kind in ('fruiting', 'tree', 'vine') else 'field'}"):
            url = ("https://commons.wikimedia.org/w/api.php?action=query&format=json&generator=search"
                   "&gsrnamespace=6&gsrlimit=50&prop=imageinfo&iiprop=url|size|mime|extmetadata&iiurlwidth=800"
                   "&iiextmetadatafilter=LicenseShortName|Artist"
                   "&gsrsearch=" + urllib.parse.quote(q + " filetype:bitmap"))
            pages = sorted((_get(url).get("query", {}).get("pages", {}) or {}).values(), key=lambda p: p.get("index", 99))
            for p in pages:
                ii = (p.get("imageinfo") or [{}])[0]
                m = ii.get("extmetadata", {})
                lic = m.get("LicenseShortName", {}).get("value", "")
                if p["title"] in seen or ii.get("mime") != "image/jpeg" or ii.get("width", 0) < 900 or BAD.search(p["title"]):
                    continue
                if not re.search(r"(?i)^(cc0|cc by(-sa)? [\d.]+|public domain|pd)", lic):
                    continue
                seen.add(p["title"])
                pool.append(dict(title=p["title"], thumb=ii.get("thumburl"), page=ii.get("descriptionurl"),
                                 license=lic, author=_strip(m.get("Artist", {}).get("value", ""))[:80],
                                 w=ii["width"], h=ii["height"]))
            time.sleep(20)
        slots = {k: [i for i, c in enumerate(pool) if re.search(f"(?i){w}", c["title"])][:4] for k, w in SLOT_WORDS.items()}
        found[cid] = dict(pool=pool, slots=slots)
        json.dump(found, open(out, "w"), ensure_ascii=False, indent=1)
        print(cid, len(pool), {k: len(v) for k, v in slots.items()}, flush=True)


INAT = "https://api.inaturalist.org/v1/observations"
# iNaturalist "Plant Phenology" (term 12): 13 flowering, 14 fruiting, 21 no flowers.
PHENO = {"flowering": 13, "harvest": 14, "vegetative": 21}


def search_inat(out):
    found = json.load(open(out)) if Path(out).exists() else {}
    for cid, (sci, common, kind) in CROPS.items():
        if cid in found and found[cid]["pool"]:
            continue
        pool, slots = [], {}
        queries = {k: f"&term_id=12&term_value_id={v}" for k, v in PHENO.items()}
        queries["seedling"] = "&q=seedling&search_on=description"
        for slot, extra in queries.items():
            url = (f"{INAT}?taxon_name={urllib.parse.quote(sci)}&photo_license=cc0,cc-by,cc-by-sa&captive=any"
                   f"&quality_grade=casual,research&order_by=votes&per_page=12{extra}")
            res = _get(url).get("results", [])
            idx = []
            for o in res:
                ph = (o.get("photos") or [None])[0]
                if not ph or ph.get("license_code") not in ("cc0", "cc-by", "cc-by-sa"):
                    continue
                dims = ph.get("original_dimensions") or {}
                if dims.get("width", 0) < 900:
                    continue
                lic = {"cc0": "CC0 1.0", "cc-by": "CC BY 4.0", "cc-by-sa": "CC BY-SA 4.0"}[ph["license_code"]]
                author = re.sub(r"^\(c\)\s*|,\s*(some|no) rights reserved.*$", "", ph.get("attribution", "")).strip()
                pool.append(dict(title=f"iNaturalist observation {o['id']}", thumb=ph["url"].replace("/square.", "/large."),
                                 preview=ph["url"].replace("/square.", "/small."),
                                 page=f"https://www.inaturalist.org/observations/{o['id']}",
                                 license=lic, author=author or "iNaturalist", w=dims.get("width"), h=dims.get("height")))
                idx.append(len(pool) - 1)
                if len(idx) == 8:
                    break
            slots[slot] = idx
            time.sleep(1.5)
        slots["main"] = slots.get("harvest", [])[:4] + slots.get("vegetative", [])[:2]
        found[cid] = dict(pool=pool, slots=slots)
        json.dump(found, open(out, "w"), ensure_ascii=False, indent=1)
        print(cid, len(pool), {k: len(v) for k, v in slots.items()}, flush=True)


def fetch(out, picks_path, raw):
    found = json.load(open(out))
    picks = json.load(open(picks_path))
    raw = Path(raw)
    raw.mkdir(parents=True, exist_ok=True)
    for key, i in picks.items():
        if i is None:
            continue
        dest = raw / (key.replace("/", "_") + ".jpg")
        if dest.exists():
            continue
        c = found[key.split("/")[0]]["pool"][i]
        for wait in (0, 15, 40):
            time.sleep(wait)
            r = subprocess.run(["curl", "-s", "-f", "--max-time", "60", "-A", UA, "-o", str(dest), c["thumb"]])
            if r.returncode == 0:
                break
        print(key, r.returncode, flush=True)
        time.sleep(3)


def build(out, picks_path, raw):
    from PIL import Image, ImageOps

    found = json.load(open(out))
    picks = json.load(open(picks_path))
    dest = ROOT / "app" / "assets" / "crops"
    dest.mkdir(parents=True, exist_ok=True)
    rows = []
    for key, i in sorted(picks.items()):
        if i is None:
            continue
        src = Path(raw) / (key.replace("/", "_") + ".jpg")
        if not src.exists():
            continue
        cid, slot = key.split("/")
        im = ImageOps.exif_transpose(Image.open(src)).convert("RGB")
        size = (720, 720) if slot == "main" else (520, 520)
        im.thumbnail(size, Image.LANCZOS)
        im.save(dest / f"{cid}_{slot}.jpg", quality=74, optimize=True, progressive=True)
        c = found[cid]["pool"][i]
        rows.append(dict(crop_id=cid, slot=slot, author=c["author"], license=c["license"], source=c["page"]))
    with open(ROOT / "data" / "crop_photo_credits.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["crop_id", "slot", "author", "license", "source"])
        w.writeheader()
        w.writerows(rows)
    json.dump(rows, open(dest / "credits.json", "w"), ensure_ascii=False, indent=0)
    print(len(rows), "photos")


def _commons_thumb(name, width):
    import hashlib
    n = name.replace(" ", "_")
    h = hashlib.md5(n.encode()).hexdigest()
    q = urllib.parse.quote(n)
    return f"https://thumb.wikimedia.org/wikipedia/commons/thumb/{h[0]}/{h[:2]}/{q}/{width}px-{q}"


LICENSES = [  # wikitext template -> licence name; anything else is refused
    (r"cc-zero|cc0", "CC0 1.0"), (r"pd-self|pd-author|\{\{pd-", "Public domain"),
    (r"cc-by-sa-4\.0", "CC BY-SA 4.0"), (r"cc-by-sa-3\.0", "CC BY-SA 3.0"), (r"cc-by-sa-2\.5", "CC BY-SA 2.5"),
    (r"cc-by-sa-2\.0", "CC BY-SA 2.0"), (r"cc-by-4\.0", "CC BY 4.0"), (r"cc-by-3\.0", "CC BY 3.0"),
    (r"cc-by-2\.5", "CC BY 2.5"), (r"cc-by-2\.0", "CC BY 2.0"),
    (r"\{\{\s*attribution\b", "Attribution"),  # Commons {{Attribution}}: any use, credit required
]


def _commons_meta(name):
    """Licence and author from the file page's wikitext (not the throttled API)."""
    url = "https://commons.wikimedia.org/wiki/File:" + urllib.parse.quote(name.replace(" ", "_")) + "?action=raw"
    t = ""
    for wait in (0, 20, 60):
        time.sleep(wait)
        t = subprocess.run(["curl", "-s", "-L", "--max-time", "40", "-A", UA, url], capture_output=True, text=True).stdout
        if t and "too many requests" not in t[:300].lower():
            break
    lic = next((n for rx, n in LICENSES if re.search(rx, t, re.I)), None)
    m = re.search(r"\|\s*(?:author|photographer)\s*=\s*(.+)", t, re.I)
    author = m.group(1).strip() if m else ""
    author = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]+)\]\]", r"\1", author)  # [[User:x|x]] -> x
    author = re.sub(r"\[\S+\s+([^\]]+)\]", r"\1", author)  # [url name] -> name
    author = re.sub(r"\{\{[^}]*\}\}|<[^>]+>|'{2,3}", "", author).strip(" .|")[:80]
    author = re.sub(r"^(User|Utilisateur|Benutzer):", "", author).strip()
    if not author:
        author = "Wikimedia Commons user" if re.search(r"\{\{\s*self\s*\|", t, re.I) else "Unknown"
    return lic, author


def commons(cat_json, inat_json, picks_json, raw):
    """Build the crop photographs from hand-picked files.

    picks: "crop/slot" -> [list, index]; list is a slot list from the Commons
    category crawl (cat_json), or "inat" for the iNaturalist pool. Commons
    licences are read from each file page; a file without a free licence is
    skipped."""
    from PIL import Image, ImageOps

    cats = json.load(open(cat_json))
    inat = json.load(open(inat_json))
    picks = json.load(open(picks_json))
    raw = Path(raw)
    raw.mkdir(parents=True, exist_ok=True)
    dest = ROOT / "app" / "assets" / "crops"
    dest.mkdir(parents=True, exist_ok=True)
    rows = []
    for key, (src, i) in sorted(picks.items()):
        cid, slot = key.split("/")
        f = raw / f"{cid}_{slot}.jpg"
        if src == "inat":
            c = inat[cid]["pool"][i]
            lic, author, page, url = c["license"], c["author"], c["page"], c["thumb"]
        else:
            name = cats[cid]["slots"][src][i]
            lic, author = _commons_meta(name)
            page = "https://commons.wikimedia.org/wiki/File:" + urllib.parse.quote(name.replace(" ", "_"))
            url = _commons_thumb(name, 960)  # a standard Wikimedia thumbnail width
            time.sleep(2)
        if not lic:
            print("no free licence, skipped:", key, page, flush=True)
            continue
        if not f.exists():
            for wait in (0, 15, 45):
                time.sleep(wait)
                if subprocess.run(["curl", "-s", "-f", "--max-time", "60", "-A", UA, "-o", str(f), url]).returncode == 0:
                    break
            time.sleep(1)
        if not f.exists():
            print("download failed:", key, flush=True)
            continue
        im = ImageOps.exif_transpose(Image.open(f)).convert("RGB")
        im.thumbnail((720, 720) if slot == "main" else (560, 560), Image.LANCZOS)
        im.save(dest / f"{cid}_{slot}.jpg", quality=74, optimize=True, progressive=True)
        if slot == "main":
            # A light copy for the crop grid, where 32 cards load at once.
            small = im.copy()
            small.thumbnail((420, 420), Image.LANCZOS)
            small.save(dest / f"{cid}_thumb.jpg", quality=72, optimize=True, progressive=True)
        rows.append(dict(crop_id=cid, slot=slot, author=author, license=lic, source=page))
        print(key, lic, author[:30], flush=True)
    with open(ROOT / "data" / "crop_photo_credits.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=["crop_id", "slot", "author", "license", "source"])
        w.writeheader()
        w.writerows(rows)
    json.dump(rows, open(dest / "credits.json", "w"), ensure_ascii=False, indent=0)
    print(len(rows), "photos")


if __name__ == "__main__":
    {"search": lambda a: search(a[0]), "inat": lambda a: search_inat(a[0]), "commons": lambda a: commons(*a), "fetch": lambda a: fetch(*a), "build": lambda a: build(*a)}[sys.argv[1]](sys.argv[2:])
