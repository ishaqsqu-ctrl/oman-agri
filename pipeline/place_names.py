"""Place names for the Map tab: wilayat seats and landforms.

    python -m pipeline.place_names --geonames cities.json --ne-places ne_10m_populated_places_simple.geojson \
        --ne-regions <dir with ne_10m_geography_regions_*.geojson>

Wilayat points: the wilayat's seat town from GeoNames cities1000 (CC BY 4.0; read from the
lutangar/cities.json mirror on GitHub), else Natural Earth populated places (public domain),
matched by name to data/wilayats.csv. A wilayat whose seat is in neither is left out and listed.
Wilayats in neither get a point inside their area from the geoBoundaries OMN ADM2 layer (2020,
"Oman National Geographic Structure", NCSI; licence "direct permission" to geoBoundaries, so a public
release needs NCSI's permission). Landforms: Natural Earth geography regions (points, elevation points, polygon centroids) whose
point falls on Oman's land grid. Writes data/place_names.csv and app/assets/map/place_names.json.
"""
import argparse
import csv
import json
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Seat names that differ from the wilayat's English name.
ALIASES = {
    "bidiyah": "badiyah", "thumrayt": "thamarit", "al_mazuna": "mazyunah", "al_awabi": "baytalawabi",
    "daba": "minadaba",
}
# Wilayat names spelt differently in the ADM2 layer.
ADM2_ALIASES = {"muhut": "mahawt"}
# Governorate seats get labels first when space is short.
SEATS = {"muscat", "salalah", "khasab", "al_buraymi", "nizwa", "sohar", "ar_rustaq", "sur", "ibra", "ibri", "hayma"}


def norm(s):
    s = unicodedata.normalize("NFKD", s)
    s = "".join(ch for ch in s if not unicodedata.combining(ch)).lower()
    s = re.sub(r"[’‘'`]", "", s)
    s = re.sub(r"^(al|as|ash|an|ar|adh|ad|at|az)[ -]", "", s)
    return re.sub(r"[^a-z]", "", s)


def on_land(lat, lon, cells, env):
    c = int((lon - env["origin_lon"]) / env["cell_deg"])
    r = int((env["origin_lat"] - lat) / env["cell_deg"])
    return any((c + dc, r + dr) in cells for dc in (-1, 0, 1) for dr in (-1, 0, 1))


def centroid(g):
    """A point inside the feature (a polygon's centroid can fall outside it)."""
    from shapely.geometry import shape
    p = shape(g).representative_point()
    return p.y, p.x


# Jabal Yibir lies on the UAE side of the border, and its Arabic name in the source does not match.
SKIP = {"jabalyibir"}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--geonames", required=True)
    ap.add_argument("--ne-places", required=True)
    ap.add_argument("--ne-regions", required=True)
    ap.add_argument("--adm2", help="geoBoundaries OMN ADM2 GeoJSON: a point inside each wilayat, for those without a seat town")
    a = ap.parse_args()
    env = json.loads((ROOT / "app/assets/map/oman_env.json").read_text())
    cells = {(c[0], c[1]) for c in env["cells"]}
    wil = list(csv.DictReader(open(ROOT / "data/wilayats.csv", encoding="utf-8")))
    geo = {norm(c["name"]): c for c in json.load(open(a.geonames, encoding="utf-8")) if c["country"] == "OM"}
    ne = {norm(f["properties"]["name"]): f for f in json.load(open(a.ne_places, encoding="utf-8"))["features"]
          if f["properties"].get("adm0_a3") == "OMN"}
    adm2 = {}
    if a.adm2:
        import difflib
        from shapely.geometry import shape
        feats = json.load(open(a.adm2, encoding="utf-8"))["features"]
        names = {norm(f["properties"]["shapeName"].replace("WILAYAT ", "")): f for f in feats}
        for w in wil:
            m = difflib.get_close_matches(ADM2_ALIASES.get(w["id"], norm(w["name_en"])), list(names), n=1, cutoff=0.75)
            if m:
                pt = shape(names[m[0]]["geometry"]).representative_point()
                adm2[w["id"]] = (pt.y, pt.x, names[m[0]]["properties"]["shapeName"], shape(names[m[0]]["geometry"]))
    rows, missing = [], []
    for w in wil:
        key = ALIASES.get(w["id"], norm(w["name_en"]))
        from shapely.geometry import Point
        poly = adm2.get(w["id"], (None,) * 4)[3]
        def inside(la, lo):  # a seat town must lie in its own wilayat
            return poly is None or poly.distance(Point(lo, la)) < 0.01
        if key in geo and inside(float(geo[key]["lat"]), float(geo[key]["lng"])):
            g = geo[key]
            lat, lon, src, page = float(g["lat"]), float(g["lng"]), "geonames", f"cities1000: {g['name']}"
        elif key in ne and inside(*centroid(ne[key]["geometry"])):
            lat, lon = centroid(ne[key]["geometry"])
            src, page = "natural_earth", f"ne_10m_populated_places: {ne[key]['properties']['name']}"
        elif w["id"] in adm2:
            lat, lon, nm, _ = adm2[w["id"]]
            src, page = "geoboundaries_adm2", f"OMN ADM2 {nm}: a point inside the wilayat (not its seat town)"
        else:
            missing.append(w["name_en"])
            continue
        if not on_land(lat, lon, cells, env):
            missing.append(f"{w['name_en']} (point off the land grid)")
            continue
        rows.append(dict(kind="wilayat", id=w["id"], name_ar=w["name_ar"], name_en=w["name_en"],
                         lat=round(lat, 4), lon=round(lon, 4), rank=1 if w["id"] in SEATS else 2,
                         elevation="", source_id=src, source_page=page))
    for f in ("points", "elevation_points", "polys"):
        p = Path(a.ne_regions) / f"ne_10m_geography_regions_{f}.geojson"
        for x in json.load(open(p, encoding="utf-8"))["features"]:
            pr = {k.lower(): v for k, v in x["properties"].items()}
            lat, lon = centroid(x["geometry"])
            if not (51.5 < lon < 60 and 16 < lat < 26.6) or not pr.get("name_ar"):
                continue
            if not on_land(lat, lon, cells, env) or norm(pr.get("name_en") or pr["name"]) in SKIP:
                continue
            rows.append(dict(kind=(pr.get("featurecla") or "").lower().replace("/", "_"), id=norm(pr.get("name_en") or pr["name"]),
                             name_ar=pr["name_ar"], name_en=pr.get("name_en") or pr["name"],
                             lat=round(lat, 4), lon=round(lon, 4), rank=1, elevation=pr.get("elevation") or "",
                             source_id="natural_earth", source_page=f"ne_10m_geography_regions_{f}: {pr['name']}"))
    with open(ROOT / "data/place_names.csv", "w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    out = [{k: r[k] for k in ("kind", "id", "name_ar", "name_en", "lat", "lon", "rank", "elevation")} for r in rows]
    (ROOT / "app/assets/map/place_names.json").write_text(json.dumps(out, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"{sum(r['kind'] == 'wilayat' for r in rows)} wilayats, {sum(r['kind'] != 'wilayat' for r in rows)} landforms")
    print("missing:", ", ".join(missing))


if __name__ == "__main__":
    main()
