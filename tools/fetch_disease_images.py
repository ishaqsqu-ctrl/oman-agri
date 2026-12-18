"""Download open disease-image datasets for the photo-diagnosis library (3.2).

Images are NOT committed to git (they are about 2 GB). They go to
`data/images_external/` (ignored by git), and from there to Supabase Storage
or to the model-evaluation set.

Only datasets whose licence allows commercial use with attribution are listed.
The licence and citation of each one is in
`data/research/2026-12-18-claude-research/disease_image_datasets.csv`;
the app must show that attribution wherever it shows these images.

Usage (from the project folder):
    python3 tools/fetch_disease_images.py            # all datasets
    python3 tools/fetch_disease_images.py plantdoc   # one dataset
"""
import json
import subprocess
import sys
import urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "data" / "images_external"

DATASETS = {
    "plantdoc": {
        "kind": "git",
        "url": "https://github.com/pratikkayal/PlantDoc-Dataset",
        "licence": "CC BY 4.0",
        "cite": "Singh et al. 2020, PlantDoc, CoDS-COMAD, doi:10.1145/3371158.3371196",
    },
    "date_palm_leaf_diseases": {
        "kind": "mendeley",
        "id": "g684ghfxvg",
        "version": 1,
        "licence": "CC BY 4.0",
        "cite": "Namoun et al. 2024, Diseases of date palm leaves dataset, Mendeley Data v1, doi:10.17632/g684ghfxvg.1",
    },
    "date_palm_dubas": {
        "kind": "mendeley",
        "id": "2nh364p2bc",
        "version": 2,
        "licence": "CC BY 4.0",
        "cite": "Mazin & Almayaly 2023, Image dataset of infected date palm leaves by dubas insects, Mendeley Data v2, doi:10.17632/2nh364p2bc.2",
    },
}


def fetch_git(name, d):
    target = OUT / name
    if target.exists():
        print(f"{name}: already downloaded")
        return
    subprocess.run(["git", "clone", "--depth", "1", d["url"], str(target)], check=True)


def fetch_mendeley(name, d):
    target = OUT / name
    target.mkdir(parents=True, exist_ok=True)
    api = (f"https://data.mendeley.com/public-api/datasets/{d['id']}/files"
           f"?folder_id=root&version={d['version']}")
    try:
        with urllib.request.urlopen(api, timeout=60) as r:
            files = json.load(r)
        for f in files:
            url = f["content_details"]["download_url"]
            dest = target / f["filename"]
            if dest.exists():
                continue
            print(f"{name}: {f['filename']}")
            urllib.request.urlretrieve(url, dest)
    except Exception as e:  # API shape or network may differ
        print(f"{name}: automatic download failed ({e}).")
        print(f"  Download it by hand from https://data.mendeley.com/datasets/{d['id']}/{d['version']}"
              f" (Download All), and unzip it into {target}")


def main():
    names = sys.argv[1:] or list(DATASETS)
    OUT.mkdir(parents=True, exist_ok=True)
    for n in names:
        d = DATASETS[n]
        (fetch_git if d["kind"] == "git" else fetch_mendeley)(n, d)
        (OUT / n / "LICENCE_AND_CITATION.txt").write_text(f"{d['licence']}\n{d['cite']}\n", encoding="utf-8")
    print(f"Done. Images are in {OUT}")


if __name__ == "__main__":
    main()
