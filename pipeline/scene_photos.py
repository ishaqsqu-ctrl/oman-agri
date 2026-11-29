"""Prepare the app's background photographs.

Each source is a freely licensed file on Wikimedia Commons. For each photo:
  assets/photos/<id>.jpg       1200 px wide, for the header
  assets/photos/<id>_blur.jpg  small, strongly blurred, for the page background
Resized and blurred copies of CC BY-SA photos stay under the same licence.
data/photo_credits.csv lists author, licence and source page, which the
licences (CC BY / CC BY-SA) require to be shown; the app shows them in Settings.

Usage: python3 -m pipeline.scene_photos RAW_DIR
RAW_DIR holds the downloaded originals named <id>.jpg.
"""
import csv
import sys
from pathlib import Path

from PIL import Image, ImageFilter, ImageOps

# id, place (ar), place (en), author, licence, Commons page
PHOTOS = [
    ("bald_sayt", "بلد سيت، الحمراء", "Bald Sayt, Al Hamra", "Izeberg007", "CC0 1.0",
     "https://commons.wikimedia.org/wiki/File:View_of_Bald_Sayt_11-2025.jpg"),
    ("misfat", "مسفاة العبريين، الحمراء", "Misfat Al Abriyeen, Al Hamra", "Broc", "CC0 1.0",
     "https://commons.wikimedia.org/wiki/File:Misfat_Al_Abriyeen_Village,_Oman.jpg"),
    ("bidiyah_palms", "واحة نخيل في بدية", "Date palm oasis, Bidiyah", "محمد حمدان الحجري", "CC BY-SA 4.0",
     "https://commons.wikimedia.org/wiki/File:Date_palm_oasis_in_Bidiyah_Oman_by_Mohammed_Al_Hajri.jpg"),
    ("wadi_bani_khalid", "فلج في وادي بني خالد", "Falaj in Wadi Bani Khalid", "Christoph Strässler", "CC BY-SA 2.0",
     "https://commons.wikimedia.org/wiki/File:Falaj_in_Wadi_Bani_Khalid,_Oman.jpg"),
    ("jebel_akhdar_gardens", "مدرجات الجبل الأخضر", "Terraced gardens, Jebel Akhdar", "Ketan Mehta", "CC BY-SA 3.0",
     "https://commons.wikimedia.org/wiki/File:Step_Gardens_of_Jebel_Akhdar_-_Oman.jpg"),
    ("al_ayn_village", "قرية العين، الجبل الأخضر", "Al-Ayn village, Jebel Akhdar", "albinfo", "CC BY-SA 4.0",
     "https://commons.wikimedia.org/wiki/File:Jebel_Akhdar_%E2%80%93_Al-Ayn_village.jpg"),
]

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "app" / "assets" / "photos"


def main(raw: Path) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for pid, ar, en, author, lic, page in PHOTOS:
        src = raw / f"{pid}.jpg"
        if not src.exists():
            print("missing", src)
            continue
        im = ImageOps.exif_transpose(Image.open(src)).convert("RGB")
        hero = im.copy()
        hero.thumbnail((1200, 1200), Image.LANCZOS)
        hero.save(OUT / f"{pid}.jpg", quality=76, optimize=True, progressive=True)
        blur = im.copy()
        blur.thumbnail((360, 360), Image.LANCZOS)
        blur = blur.filter(ImageFilter.GaussianBlur(10))
        blur.save(OUT / f"{pid}_blur.jpg", quality=72, optimize=True)
        rows.append(dict(id=pid, place_ar=ar, place_en=en, author=author, license=lic, source=page))
        print(pid, hero.size, (OUT / f"{pid}.jpg").stat().st_size // 1024, "KB")
    with open(ROOT / "data" / "photo_credits.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["id", "place_ar", "place_en", "author", "license", "source"])
        w.writeheader()
        w.writerows(rows)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
