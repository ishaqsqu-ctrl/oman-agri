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
    ("bidiyah_palms", "واحة نخيل في بدية", "Date palm oasis, Bidiyah", "محمد حمدان الحجري", "CC BY-SA 4.0",
     "https://commons.wikimedia.org/wiki/File:Date_palm_oasis_in_Bidiyah_Oman_by_Mohammed_Al_Hajri.jpg"),
    ("jebel_akhdar_gardens", "مدرجات الجبل الأخضر", "Terraced gardens, Jebel Akhdar", "Ketan Mehta", "CC BY-SA 3.0",
     "https://commons.wikimedia.org/wiki/File:Step_Gardens_of_Jebel_Akhdar_-_Oman.jpg"),
    ("farm_plots", "حقول في العين، الجبل الأخضر", "Fields at Al Ain, Jebel Akhdar", "dconvertini", "CC BY-SA 4.0",
     "https://commons.wikimedia.org/wiki/File:Al_Ain,_Jabel_Akhdar,_Oman_2024_6.jpg"),
    ("nizwa_fields", "حقول خضراء في نزوى", "Green fields, Nizwa", "hotshoe!", "CC BY 2.0",
     "https://commons.wikimedia.org/wiki/File:Nizwa_flickr02.jpg"),
    ("riwaygh_fields", "مزارع في رويغ", "Farms at Riwaygh", "dconvertini", "CC BY-SA 2.0",
     "https://commons.wikimedia.org/wiki/File:Riwaygh,_Oman_-_2024-11_10.jpg"),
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
        # Softened, not smeared: the farm must still read as a real place.
        blur.thumbnail((720, 720), Image.LANCZOS)
        blur = blur.filter(ImageFilter.GaussianBlur(3))
        blur.save(OUT / f"{pid}_blur.jpg", quality=72, optimize=True)
        rows.append(dict(id=pid, place_ar=ar, place_en=en, author=author, license=lic, source=page))
        print(pid, hero.size, (OUT / f"{pid}.jpg").stat().st_size // 1024, "KB")
    with open(ROOT / "data" / "photo_credits.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=["id", "place_ar", "place_en", "author", "license", "source"])
        w.writeheader()
        w.writerows(rows)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
