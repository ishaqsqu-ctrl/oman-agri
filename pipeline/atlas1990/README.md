# atlas1990 — land suitability from the 1990 General Soil Map of Oman

Digitises the land suitability classes (S1, S2, N) of the *General Soil Map of the Sultanate of
Oman* (Ministry of Agriculture and Fisheries with FAO, 1990) from phone photos of its 56 map sheets.
The photos are **not** in the repository (copyright of the Ministry); run from a work directory that
holds them as `atlas/maps/mNN.jpg`.

| Step | Script | What it does |
|---|---|---|
| 1 | `sheets.py` | Photo → sheet number, and each sheet's extent (1° of latitude × 0.75° of longitude, from the atlas index sheet). |
| 2 | `corners.json` | The four frame corners of each sheet in its photo, marked by hand on a pixel grid. |
| 3 | `georef.py` | Snaps each frame edge to the printed frame line (RANSAC quadratic fit, so page curl is followed). |
| 4 | `warp.py` | Resamples each sheet to a 0.0025° lat/lon grid (Coons patch between the four curved edges). |
| 5 | `classify.py` | Colour classes in CIELAB after a per-sheet white balance: dark green S1, light green S2, yellow N, blue sea. |
| 6 | `finalize.py` | Oman mask, fills map lines and numbers from the nearest coloured pixel, 5×5 majority, 0.01° majority grid. |
| 7 | `export.py` | `app/assets/map/land_class_1990.png`. |

```
cd <work dir with atlas/maps>
python <repo>/pipeline/atlas1990/warp.py && python <repo>/pipeline/atlas1990/classify.py \
  && python <repo>/pipeline/atlas1990/finalize.py && python <repo>/pipeline/atlas1990/export.py
```

**Checks.** Overlaying the OpenStreetMap coastline and border on every georeferenced sheet: they
match within about 1–3 km (worst on the Dhofar coast sheets 53, 54 and 56). Area shares from the
result against the atlas's own Table 5: S1 2.85 % (atlas 2.52 %), S2 5.10 % (atlas 4.55 %).

**Gaps.** Sheets 2 (north Musandam) and 8 (around Ibri, 23–24° N, 55.5–56.25° E) were not
photographed; their land is class 4 ("no sheet"). Map unit numbers (1–61) are printed too small in
the photos to read by machine, so only the land class is digitised.

**Licence.** © 1990 Ministry of Agriculture and Fisheries. A digitised copy of the map is a
reproduction: public release of the app needs the Ministry's written permission (or its GIS file).
