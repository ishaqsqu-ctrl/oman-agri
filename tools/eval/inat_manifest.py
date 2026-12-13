"""Build the photo-diagnosis evaluation set (PLAN 3.2) from iNaturalist.

Only research-grade observations (identity agreed by the community) inside
Oman, for taxa in the closed pest library. The manifest keeps links and
licence/attribution only; photos are not copied into the repository.

    python3 tools/eval/inat_manifest.py data/pests.csv tools/eval/inat_oman.csv
"""
import csv, json, re, sys, time, urllib.parse, urllib.request

API = "https://api.inaturalist.org/v1/observations"
OMAN = 7356
LICENSES = "cc0,cc-by,cc-by-nc,cc-by-sa,cc-by-nc-sa"


def taxon_names(sci: str) -> list[str]:
    """Searchable binomials/genera from a library scientific name."""
    out = []
    for part in re.split(r"[;,]| and ", sci):
        part = re.sub(r"\(.*?\)", "", part).strip()
        words = part.split()
        if len(words) >= 2 and words[0][0].isupper() and words[1].islower() and words[1] not in ("spp.", "sp.", "f.", "pv.", "s.l."):
            out.append(f"{words[0]} {words[1]}")
        elif words and words[0][0].isupper() and re.fullmatch(r"[A-Z][a-z]+", words[0]) and "virus" not in part.lower():
            out.append(words[0])
    return list(dict.fromkeys(out))


def fetch(name: str, per_page: int = 30) -> list[dict]:
    q = urllib.parse.urlencode({"taxon_name": name, "place_id": OMAN, "quality_grade": "research",
                                "photos": "true", "photo_license": LICENSES, "per_page": per_page,
                                "order_by": "observed_on"})
    req = urllib.request.Request(f"{API}?{q}", headers={"User-Agent": "oman-agri-eval/1.0"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)["results"]


def main(pests_csv: str, out_csv: str) -> None:
    rows = []
    for p in csv.DictReader(open(pests_csv, encoding="utf-8")):
        for name in taxon_names(p["scientific_name"]):
            for o in fetch(name):
                for ph in o.get("photos", [])[:1]:
                    rows.append({
                        "pest_id": p["id"], "taxon_query": name, "taxon": o["taxon"]["name"],
                        "observation": o["uri"], "observed_on": o.get("observed_on") or "",
                        "place": o.get("place_guess") or "",
                        "photo_url": ph["url"].replace("square", "medium"),
                        "license": ph.get("license_code") or "", "attribution": ph.get("attribution") or "",
                    })
            time.sleep(1.1)  # iNaturalist asks for ~1 request/second
    with open(out_csv, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]) if rows else ["pest_id"], lineterminator="\n")
        w.writeheader(); w.writerows(rows)
    by = {}
    for r in rows: by[r["pest_id"]] = by.get(r["pest_id"], 0) + 1
    print(len(rows), "photos;", by)


if __name__ == "__main__":
    main(*sys.argv[1:3])
