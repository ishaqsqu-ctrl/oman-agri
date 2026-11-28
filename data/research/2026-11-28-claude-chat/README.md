# حزمة بحثية: ملاءمة المحاصيل العالمية لأقاليم عُمان (مسودة، غير مراجَعة)
# Research package: world-crop suitability for Oman's climate zones (DRAFT, not reviewed)

Produced in a Claude chat on 2026-11-28. **Nothing here is imported into the app.**
The files sit outside the validated tables (`data/crops.csv`, `data/crop_requirements.csv`, …),
so `python3 -m data.validate data/` and the published snapshot are unaffected.
Every row is `draft` in the repo's sense: it must be checked against its source and
reviewed by the owner before any of it is copied into a published table.

## Files

| File | Rows | What it holds |
|---|---|---|
| `crop_list_world.csv` | 334 | World crop list: Arabic / English / scientific name, category (vegetable, fruit, cereal, fodder, oil, spice, medicinal, ornamental, …), sub-group, FAO ICC code, source. Includes Omani crops (Omani lime, naranj, quince, Khalas/Fard dates, Omani garlic, etc.). |
| `oman_crop_suitability.csv` | 334 | EcoCrop-style temperature suitability score (0–100) of each crop in 9 climate zones, overall class, best zone, best sowing date, zones ≥ 75, and notes from Omani papers where the model is known to be weak. |
| `oman_station_normals_1991_2020.csv` | long format | Monthly normals per station (Muscat, Sohar, Sur, Masirah, Nizwa, Buraimi, Thumrait, Salalah, Saiq/Jabal Akhdar, Qairoon Hairiti, Khasab): mean max/min °C, rain mm, relative humidity %. Converted from °F / inches. |
| `oman-crops-sources.md` | — | Literature review of peer-reviewed sources on crops grown in Oman, with DOIs (verified) and "(لم يُقرأ كاملاً)" marks on papers read only as abstracts. |

The two long-form reports stay as Claude Docs (export to Markdown from each doc's menu if a copy is wanted here):
- Zoning of Oman by climate & terrain (incl. Jabal Akhdar, Jabal Shams, Jabal Abyad, Ashkharah, station appendix): https://claude.ai/artifact/Upyqw4eBYL6eGZs4ZSCBaF
- Crop suitability study: https://claude.ai/artifact/UBAwi9HX9Wwrx4zYstDx4B

## Climate zones used in the suitability file

| Column | Zone | Representative station |
|---|---|---|
| 1 | المرتفعات الباردة — cool highlands (Jabal Akhdar, Jabal Shams, Jabal Abyad > ~1500 m) | Saiq (~2000 m) |
| 2 | الأودية الداخلية — interior wadis & piedmont | Nizwa |
| 3 | الساحل الشمالي — northern hot-humid coast (Muscat, Batinah) | Muscat |
| 5 | الساحل الشرقي — eastern coast (Ras al Hadd) | Sur |
| 6 | السهول الغربية — western interior plains (Dhahirah, Buraimi) | Buraimi |
| 8 | ساحل بحر العرب — Arabian Sea coast (Masirah, Ashkharah, Duqm) | Masirah |
| 9أ | سهل صلالة — Salalah plain (khareef) | Salalah |
| 9ب | جبال ظفار — Dhofar mountains (khareef) | Qairoon Hairiti |
| 9ج | النجد — Najd plateau behind the Dhofar mountains | Thumrait |

Zones 4 (Musandam) and 7 (central desert) have no station series in this package, so they have no score column.
No published station exists for Jabal Shams, Jabal Abyad or Ashkharah; those are described from papers and NASA POWER only.

## Method (for the suitability scores)

- EcoCrop model (FAO), re-implemented after the Recocrop C++ code (Hijmans): half-month steps; trapezoid on mean temperature (TMIN, TOPMN, TOPMX, TMAX); kill-temperature limit on Tmin; minimum over the growing window, maximum over sowing dates; duration = GMIN + min(30, GMAX − GMIN).
- Crop parameters: EcoCrop database as shipped in Recocrop (1,710 species) — matches the existing `ecocrop` source in `data/sources.csv`.
- Our additions: perennials scored year-round; high-chill deciduous fruit allowed only where the coldest-month mean ≤ 12 °C (in practice Saiq only); **irrigation assumed, rainfall ignored**; soil, salinity and water availability **not** considered.
- Classes (my cut-offs, not FAO's): high ≥ 75, medium 50–74, low 25–49, unsuitable < 25. Result: 257 high, 16 medium, 19 low, 3 unsuitable (pear, persimmon, pistachio), 39 not assessed (no EcoCrop match).
- Known weak spots, flagged in `ملاحظات`: date palm and Omani lime score lower in the interior than practice shows; rice ignores water demand.

## Sources and their reliability

| Source | Use | Reliability |
|---|---|---|
| FAO, World Programme for the Census of Agriculture 2010, Appendix 4 (ICC) | crop list & codes | official |
| FAO EcoCrop (via Recocrop R package) | temperature requirements | dataset, coarse |
| Climates to Travel (climatestotravel.com), normals 1991–2020 | station normals | **non-academic** — replace with DGMet / opendata.gov.om before publishing |
| NASA POWER (MERRA-2), 2001–2025 | Ashkharah & Sur check | modelled reanalysis |
| Peer-reviewed papers listed in `oman-crops-sources.md` | Omani crop notes, zoning | peer-reviewed (DOIs verified) |

## Suggested integration (for Claude Code)

1. Add source rows to `data/sources.csv` for FAO WCA 2010 App. 4, Climates to Travel (reliability 1) and NASA POWER; reuse `ecocrop` and `fao56`.
2. Pick crops worth adding to `crops.csv` (e.g. those with ≥ 75 in at least one zone and a farmer use in Oman). Give each a stable `id`, `status=draft`, `source_id`, `source_page`.
3. Fill `crop_requirements.csv` (`t_min, t_opt_low, t_opt_high, t_max, season_days_min/max`) from EcoCrop for those crops — the numbers behind the scores — as `draft`.
4. Map the 9 zones to `wilayats.csv` (a `zone` column or a new `climate_zones.csv` table) and store per-zone scores in a new table only after the owner agrees on the schema.
5. Run `python3 -m data.validate data/` and the tests; nothing goes `published` until the owner reviews it (`reviewed_by`, `reviewed_at`).

## Integration status (2026-11-28, Claude Code)

| Step | Done | Notes |
|---|---|---|
| 1 Sources | ✅ | `fao_wca2010` (FAO WCA 2010 Vol. 1, App. 4 ICC; reliability 3), `climates_to_travel` (reliability 1), `nasa_power` (reliability 2) added to `data/sources.csv`. |
| 2 Crops | ✅ | **143 crops** with overall class "عالية" added to `crops.csv` as `draft` by `integrate.py`. `source_id=fao_wca2010`; `source_page` names the ICC code, sub-group and the zones scoring ≥ 75. |
| 3 Requirements | ✅ | One `crop_requirements.csv` row per new crop, `draft`, `source_id=ecocrop_openclim`, filled from `EcoCrop_DB.csv` with the mapping in `data/SOURCES_NOTES.md`. `ece_*` and `chill_hours_min` empty. |
| 4 Zones | ⏸ | Waits for the owner to agree the schema (a `zone` column in `wilayats.csv` or a `climate_zones.csv` table). |
| 5 Validate / tests | ✅ | `python3 -m data.validate data/` OK; pytest and Flutter tests pass; `app/assets/seed/knowledge.json` regenerated. The app shows published rows only, so drafts stay hidden until review. |

Re-run: `python3 -I data/research/2026-11-28-claude-chat/integrate.py <EcoCrop_DB.csv> --write` on a clean
checkout of the two CSVs. `integration_report.txt` lists each of the 114 skipped rows and why:

- **already in `crops.csv`** (same species, Arabic name or EcoCrop record): e.g. tomato, alfalfa, all grape and onion rows.
- **merged** into one crop of the same species (categories combined): e.g. maize grain/silage/sweet → `corn` (cereal|forage); beetroot/chard/fodder beet → `red_beet`; clover seed/fodder → `clover_fodder`.
- **no schema category** (45 rows: fibre, annual oilseeds such as sesame and sunflower seed, sugar, beverages, tobacco, rubber, "other") — needs an owner decision on a new category (e.g. `industrial`). Groundnut and soybean went in as `legume`; olive as `fruit`; argan, jojoba and oil palm as `tree`.
- **no EcoCrop record in the OpenCLIM copy**: molokhia (*Corchorus olitorius*), mushroom, mixed grain.
- **opium poppy**: excluded, cultivation is prohibited in Oman.

Review items for the owner: (a) 15 rows named only by genus in the FAO list got a species chosen in
`integrate.py` (`GENUS_CHOICE`, e.g. oats → *Avena sativa*, zucchini → *Cucurbita pepo*), and 6 misspelt names
were mapped (`ALIASES`); both are stated in each row's `source_page`. (b) Rows scored with a related
species' parameters say so in `source_page` (e.g. sidr *Ziziphus spina-christi* uses *Z. mauritiana*).
(c) The suitability is temperature-only with irrigation assumed — not soil, salinity or water.
