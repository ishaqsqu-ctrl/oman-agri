"""Compare photo-diagnosis providers on labelled images (PLAN 3.2, research merge step 7).

Three steps:

    # 1. Pick the images (free): N per label from the datasets in data/images_external/
    python3 tools/eval/diagnosis_eval.py manifest --per-label 10 --out tools/eval/results/plantdoc_manifest.csv

    # 2. Ask a provider (COSTS MONEY): prints the estimate and stops unless --spend is given
    python3 tools/eval/diagnosis_eval.py run tools/eval/results/plantdoc_manifest.csv \
        --out tools/eval/results/plantdoc_claude.jsonl [--spend]

    # 3. Score (free)
    python3 tools/eval/diagnosis_eval.py score tools/eval/results/plantdoc_claude.jsonl

The model may only choose from the crop's closed pest library (data/crop_pests.csv),
or "healthy", or "unknown", exactly as the app will ask it. Scoring uses the same
thresholds as the routing rule in calc_engine/lib/src/diagnosis.dart.

PlantDoc and the date-palm datasets are NOT Omani field photos confirmed by an engineer.
Their scores compare providers; they never open automatic diagnosis (design_3.2 gate).
"""
from __future__ import annotations

import argparse
import base64
import csv
import io
import json
import random
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
IMAGES = ROOT / "data" / "images_external"
LABEL_MAP = Path(__file__).with_name("diagnosis_label_map.csv")
DATASET_DIRS = {"plantdoc": ["plantdoc/train", "plantdoc/test"]}

# Same as diagnose() in calc_engine/lib/src/diagnosis.dart.
THRESHOLD, MIN_MARGIN, QUARANTINE_FLOOR = 0.70, 0.15, 0.30
GATE_ACCURACY = 0.85  # design_3.2: first answer right on 85% of in-library photos

MODEL = "claude-opus-5-5"
# Rough cost per image for the estimate only (about 2.5k input and 0.6k output tokens
# at $4 / $20 per million); the real cost is read from each response's usage.
EST_USD_PER_IMAGE = 0.025
IMAGE_SUFFIXES = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".webp": "image/webp"}
MAX_SIDE = 1568  # larger images are scaled down before sending


def load_library(data_dir: Path = ROOT / "data") -> tuple[dict, dict]:
    """Pests by id, and pest ids by crop."""
    pests = {r["id"]: r for r in csv.DictReader(open(data_dir / "pests.csv", encoding="utf-8"))}
    by_crop: dict[str, list[str]] = defaultdict(list)
    for r in csv.DictReader(open(data_dir / "crop_pests.csv", encoding="utf-8")):
        by_crop[r["crop_id"]].append(r["pest_id"])
    return pests, dict(by_crop)


def load_label_map(path: Path = LABEL_MAP) -> list[dict]:
    return list(csv.DictReader(open(path, encoding="utf-8")))


# ---------- 1. manifest ----------

def build_manifest(label_map: list[dict], per_label: int, seed: int = 18, images: Path = IMAGES) -> list[dict]:
    """per_label images for each mapped label, drawn reproducibly from all of its folders."""
    rng = random.Random(seed)
    out = []
    for m in label_map:
        files = []
        for d in DATASET_DIRS.get(m["dataset"], [m["dataset"]]):
            folder = images / d / m["label"]
            if folder.is_dir():
                files += sorted(p for p in folder.iterdir() if p.suffix.lower() in IMAGE_SUFFIXES)
        rng.shuffle(files)
        for p in files[:per_label]:
            out.append({"image": str(p.relative_to(images)), "dataset": m["dataset"], "label": m["label"],
                        "crop_id": m["crop_id"], "expected": m["expected"]})
    return out


# ---------- 2. run ----------

def answer_schema(choices: list[str]) -> dict:
    return {
        "type": "object",
        "properties": {
            "candidates": {
                "type": "array",
                "items": {
                    "type": "object",
                    "properties": {
                        "pest_id": {"type": "string", "enum": choices},
                        "confidence": {"type": "number"},
                    },
                    "required": ["pest_id", "confidence"],
                    "additionalProperties": False,
                },
            },
            "visible_signs": {"type": "string"},
        },
        "required": ["candidates", "visible_signs"],
        "additionalProperties": False,
    }


def prompt_for(crop_id: str, pest_ids: list[str], pests: dict) -> str:
    lines = [
        f"This photo is from a {crop_id.replace('_', ' ')} plant in Oman.",
        "Choose only from this closed list of the crop's pests and diseases, or 'healthy', or 'unknown'.",
        "Never name anything outside the list: if the problem is not on it, or you cannot tell, answer 'unknown'.",
        "Give up to 3 candidates, most likely first, each with a confidence from 0 to 1.",
        "Confidences should be honest: a photo alone rarely proves a virus or a bacterium.",
        "",
    ]
    for pid in pest_ids:
        p = pests[pid]
        signs = (p.get("symptoms_en") or "").strip().replace("\n", " ")
        lines.append(f"- {pid}: {p['name_en']} ({p.get('scientific_name', '')}). Signs: {signs[:300]}")
    lines.append("- healthy: no pest or disease visible")
    lines.append("- unknown: a problem not on this list, or not possible to tell from the photo")
    return "\n".join(lines)


def encode_image(path: Path) -> tuple[str, str]:
    """(media_type, base64), scaled down so the longest side is at most MAX_SIDE."""
    from PIL import Image

    with Image.open(path) as im:
        im = im.convert("RGB")
        if max(im.size) > MAX_SIDE:
            im.thumbnail((MAX_SIDE, MAX_SIDE))
        buf = io.BytesIO()
        im.save(buf, format="JPEG", quality=90)
    return "image/jpeg", base64.standard_b64encode(buf.getvalue()).decode()


def ask_claude(client, row: dict, pests: dict, library: dict, images: Path = IMAGES) -> dict:
    """One photo, one request. Returns the parsed answer plus usage."""
    pest_ids = library.get(row["crop_id"], [])
    media, data = encode_image(images / row["image"])
    response = client.beta.messages.create(
        model=MODEL,
        max_tokens=16000,
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",
        output_config={"effort": "medium", "format": {"type": "json_schema", "schema": answer_schema(pest_ids + ["healthy", "unknown"])}},
        messages=[{
            "role": "user",
            "content": [
                {"type": "image", "source": {"type": "base64", "media_type": media, "data": data}},
                {"type": "text", "text": prompt_for(row["crop_id"], pest_ids, pests)},
            ],
        }],
    )
    if response.stop_reason == "refusal":
        return {"error": "refusal", "served_by": response.model}
    text = next((b.text for b in response.content if b.type == "text"), "")
    try:
        answer = json.loads(text)
    except json.JSONDecodeError:
        return {"error": "bad_json", "served_by": response.model}
    u = response.usage
    return {
        "candidates": answer["candidates"][:3],
        "visible_signs": answer.get("visible_signs", ""),
        "served_by": response.model,
        "input_tokens": u.input_tokens,
        "output_tokens": u.output_tokens,
    }


def run(manifest: list[dict], out: Path, spend: bool, client=None) -> int:
    done = set()
    if out.exists():
        done = {json.loads(line)["image"] for line in out.read_text(encoding="utf-8").splitlines() if line.strip()}
    todo = [r for r in manifest if r["image"] not in done]
    print(f"{len(todo)} images to ask ({len(done)} already done), model {MODEL}; "
          f"estimated cost about ${len(todo) * EST_USD_PER_IMAGE:.2f}.")
    if not spend:
        print("Nothing sent. Add --spend once the owner has approved this cost.")
        return 0
    if client is None:
        import anthropic

        client = anthropic.Anthropic()  # ANTHROPIC_API_KEY, or the session's saved credential
    pests, library = load_library()
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("a", encoding="utf-8") as f:
        for i, row in enumerate(todo, 1):
            result = ask_claude(client, row, pests, library)
            f.write(json.dumps({**row, **result}, ensure_ascii=False) + "\n")
            f.flush()
            print(f"{i}/{len(todo)} {row['label']}: {result.get('candidates', result.get('error'))}")
    return 0


# ---------- 3. score ----------

def top(candidates: list[dict]) -> tuple[str | None, float, float]:
    """Top pest id, its confidence, and the margin to the second (clamped to 0..1)."""
    c = sorted(({"pest_id": x["pest_id"], "confidence": min(max(float(x["confidence"]), 0.0), 1.0)}
                for x in candidates), key=lambda x: -x["confidence"])
    if not c:
        return None, 0.0, 0.0
    second = c[1]["confidence"] if len(c) > 1 else 0.0
    return c[0]["pest_id"], c[0]["confidence"], c[0]["confidence"] - second


def score(results: list[dict], pests: dict) -> dict:
    """Per crop: accuracy on in-library photos, behaviour on the rest, and the gate check."""
    crops: dict[str, Counter] = defaultdict(Counter)
    confusions: Counter = Counter()
    usage = Counter()
    for r in results:
        k = crops[r["crop_id"]]
        k["photos"] += 1
        if "error" in r:
            k["errors"] += 1
            continue
        usage["input_tokens"] += r.get("input_tokens", 0)
        usage["output_tokens"] += r.get("output_tokens", 0)
        pid, conf, margin = top(r["candidates"])
        exp = r["expected"]
        right = pid == exp
        confident = conf >= THRESHOLD and margin >= MIN_MARGIN
        if exp in pests:  # an in-library pest: this is what the gate counts
            k["in_library"] += 1
            k["in_library_right"] += right
            if pests[exp].get("referral") == "ministry":
                k["quarantine"] += 1
                if not any(c["pest_id"] == exp and float(c["confidence"]) >= QUARANTINE_FLOOR for c in r["candidates"]):
                    k["quarantine_missed"] += 1
        elif exp == "healthy":
            k["healthy"] += 1
            k["healthy_right"] += right
        else:  # not in the library: the only right answer is unknown
            k["out_of_library"] += 1
            k["said_unknown"] += right
        if not right:
            confusions[(r["crop_id"], exp, pid)] += 1
            k["confident_wrong"] += confident and pid not in ("unknown", None)
    report = {}
    for crop, k in sorted(crops.items()):
        acc = k["in_library_right"] / k["in_library"] if k["in_library"] else None
        report[crop] = {
            **{x: k[x] for x in ("photos", "errors", "in_library", "in_library_right", "healthy", "healthy_right",
                                  "out_of_library", "said_unknown", "confident_wrong", "quarantine", "quarantine_missed")},
            "accuracy": acc,
            "meets_85": acc is not None and acc >= GATE_ACCURACY and k["quarantine_missed"] == 0,
        }
    cost = usage["input_tokens"] * 4 / 1e6 + usage["output_tokens"] * 20 / 1e6
    return {"crops": report, "confusions": [
        {"crop_id": c, "expected": e, "answered": a, "count": n} for (c, e, a), n in confusions.most_common()
    ], "cost_usd": round(cost, 2), "gate_note": "Not Omani engineer-confirmed photos: comparison only, never opens the gate."}


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    m = sub.add_parser("manifest")
    m.add_argument("--per-label", type=int, default=10)
    m.add_argument("--seed", type=int, default=18)
    m.add_argument("--out", type=Path, required=True)
    r = sub.add_parser("run")
    r.add_argument("manifest", type=Path)
    r.add_argument("--out", type=Path, required=True)
    r.add_argument("--spend", action="store_true", help="really send the photos (costs money)")
    s = sub.add_parser("score")
    s.add_argument("results", type=Path)
    a = ap.parse_args(argv)

    if a.cmd == "manifest":
        rows = build_manifest(load_label_map(), a.per_label, a.seed)
        a.out.parent.mkdir(parents=True, exist_ok=True)
        with a.out.open("w", encoding="utf-8", newline="") as f:
            w = csv.DictWriter(f, fieldnames=["image", "dataset", "label", "crop_id", "expected"], lineterminator="\n")
            w.writeheader()
            w.writerows(rows)
        print(f"wrote {len(rows)} images to {a.out}")
        print(dict(Counter(r["crop_id"] for r in rows)))
        return 0
    if a.cmd == "run":
        return run(list(csv.DictReader(open(a.manifest, encoding="utf-8"))), a.out, a.spend)
    results = [json.loads(line) for line in a.results.read_text(encoding="utf-8").splitlines() if line.strip()]
    print(json.dumps(score(results, load_library()[0]), ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
