"""Column specs per CSV file. Headers equal DB column names
(supabase/migrations/20261103000001_core_knowledge.sql, 20261104000003_crop_kc_monthly.sql,
20261130000006_farms.sql, 20261130000007_crop_field_trials.sql, 20261218000022_planting_windows.sql)."""

STATUSES = ("draft", "reviewed", "published")
CATEGORIES = ("vegetable", "fruit", "legume", "cereal", "forage", "ornamental", "medicinal_aromatic", "tree")
LIFECYCLES = ("annual", "perennial", "tree")
SOURCE_TYPES = ("ministry", "university", "fao", "peer_reviewed", "dataset", "other")
STAGES = ("initial", "development", "mid", "late")
TEXTURES = ("sand", "loam", "clay")
PEST_KINDS = ("insect", "mite", "fungus", "oomycete", "bacterium", "phytoplasma", "virus", "nematode")
REFERRALS = ("engineer", "ministry")

META = ["status", "source_id", "source_page", "reviewed_by", "reviewed_at"]

# kind: text | int (int4) | smallint (int2) | num | enum:<NAME> | enums:<NAME> (pipe-separated array)
#       | months (pipe-separated month numbers 1..12 -> smallint[])
# A column is required when its DB column is NOT NULL.
# (column, kind, required)
COLUMNS: dict[str, list[tuple[str, str, bool]]] = {
    "sources.csv": [
        ("id", "text", True), ("title", "text", True), ("publisher", "text", True),
        ("year", "int", False), ("url", "text", False),
        ("type", "enum:SOURCE_TYPES", True), ("reliability", "smallint", False),
    ],
    "governorates.csv": [("id", "text", True), ("name_ar", "text", True), ("name_en", "text", True)],
    "wilayats.csv": [
        ("id", "text", True), ("governorate_id", "text", True),
        ("name_ar", "text", True), ("name_en", "text", True),
    ],
    "crops.csv": [
        ("id", "text", True), ("name_ar", "text", True), ("name_en", "text", True),
        ("scientific_name", "text", False), ("categories", "enums:CATEGORIES", True),
        ("lifecycle", "enum:LIFECYCLES", False), ("notes_ar", "text", False), ("notes_en", "text", False),
    ],
    "crop_requirements.csv": [
        ("crop_id", "text", True),
        ("t_min", "num", False), ("t_opt_low", "num", False), ("t_opt_high", "num", False), ("t_max", "num", False),
        ("chill_hours_min", "int", False), ("ece_threshold", "num", False), ("ece_slope", "num", False),
        ("ph_min", "num", False), ("ph_max", "num", False), ("textures", "enums:TEXTURES", False),
        ("alt_min", "int", False), ("alt_max", "int", False),
        ("season_days_min", "int", False), ("season_days_max", "int", False),
    ],
    "crop_stages.csv": [
        ("crop_id", "text", True), ("seq", "smallint", True), ("stage", "enum:STAGES", True),
        ("duration_days", "int", True), ("kc", "num", True),
    ],
    "crop_kc_monthly.csv": [
        ("crop_id", "text", True), ("month", "smallint", True), ("kc", "num", True),
    ],
    # FAO-56 Table 22 (PLAN step 1.3), migration 20261130000006_farms.sql.
    "crop_water_params.csv": [
        ("crop_id", "text", True), ("root_depth_min_m", "num", False), ("root_depth_max_m", "num", False),
        ("depletion_p", "num", False),
        # Mean maximum crop height h (FAO-56 Table 12), for the Kc climate correction (eq. 62/65);
        # migration 20261218000023_crop_height.sql.
        ("crop_height_min_m", "num", False), ("crop_height_max_m", "num", False),
    ],
    # Unfamiliar crops needing Omani field trials (SPEC §4), migration 20261130000007_crop_field_trials.sql.
    "crop_field_trials.csv": [("crop_id", "text", True), ("note_ar", "text", False), ("note_en", "text", False)],
    # Prohibited pesticides, Ministerial Decision 160/2023 List A (migration 20261211000009_banned_pesticides.sql).
    "banned_pesticides.csv": [
        ("seq", "int", True), ("common_name", "text", True), ("use_ar", "text", False), ("use_codes", "text", False),
        ("trade_examples", "text", False), ("cas_rn", "text", False),
    ],
    # Fertilizer knowledge (PLAN 2.1; migration 20261212000010_fertilizer_knowledge.sql).
    "crop_nutrient_uptake.csv": [
        ("crop_id", "text", True), ("n_per_unit", "num", True), ("p2o5_per_unit", "num", True),
        ("k2o_per_unit", "num", True), ("unit", "text", True), ("basis", "text", True), ("source_row", "text", False),
    ],
    "tree_nutrient_rates.csv": [
        ("crop_id", "text", True), ("age_from_years", "int", True), ("age_to_years", "int", False),
        ("n_g_per_tree_year", "num", False), ("p_g_per_tree_year", "num", False), ("k_g_per_tree_year", "num", False),
        ("printed_as", "text", False), ("splits_note", "text", False),
    ],
    "fertilizer_products.csv": [
        ("id", "text", True), ("name_ar", "text", True), ("name_en", "text", True), ("n_pct", "num", True),
        ("p2o5_pct", "num", True), ("k2o_pct", "num", True), ("ca_pct", "num", False), ("s_pct", "num", False),
        ("mg_pct", "num", False), ("fe_pct", "num", False),
    ],
    "soil_test_classes.csv": [
        ("nutrient", "text", True), ("unit", "text", True), ("very_low_below", "num", True), ("low_below", "num", True),
        ("medium_below", "num", True), ("high_below", "num", True), ("relative_yield_very_low", "text", False),
        ("relative_yield_low", "text", False), ("relative_yield_medium", "text", False), ("relative_yield_high", "text", False),
    ],
    # Omani area and production by crop (NCSI yearbook); the engine derives the default target yield.
    "omani_crop_production.csv": [
        ("crop_id", "text", True), ("year", "int", True), ("area_feddan", "num", True), ("production_t", "num", True),
        ("source_row", "text", False),
    ],
    "nutrient_recovery.csv": [
        ("nutrient", "text", True), ("source_kind", "text", True), ("recovery_min_pct", "num", True),
        ("recovery_max_pct", "num", True),
    ],
    # Closed pest and disease library (PLAN 3.1; migration 20261213000015_pest_library.sql).
    "pests.csv": [
        ("id", "text", True), ("name_ar", "text", True), ("name_en", "text", True),
        ("scientific_name", "text", False), ("kind", "enum:PEST_KINDS", True),
        ("referral", "enum:REFERRALS", False), ("referral_reason_ar", "text", False), ("referral_reason_en", "text", False),
        ("symptoms_ar", "text", False), ("symptoms_en", "text", False),
        ("prevention_ar", "text", False), ("prevention_en", "text", False),
    ],
    "crop_pests.csv": [
        ("crop_id", "text", True), ("pest_id", "text", True), ("parts_ar", "text", False), ("parts_en", "text", False),
        ("active_months", "months", False), ("months_note_ar", "text", False), ("months_note_en", "text", False),
    ],
    # Winter chill a fruit tree needs, in hours between 0 and 7.2 °C (research merge step 4;
    # migration 20261218000024_crop_chill.sql). Its own table so each value keeps its own source.
    "crop_chill.csv": [
        ("crop_id", "text", True), ("chill_hours_min", "int", True),
        ("note_ar", "text", False), ("note_en", "text", False),
    ],
    # Published planting windows in Oman (research merge step 2; migration 20261218000022_planting_windows.sql).
    # region: a governorate id, or "oman" for the whole country. A window may run over the new year.
    "crop_planting_windows.csv": [
        ("crop_id", "text", True), ("region", "text", True),
        ("start_month", "smallint", True), ("start_day", "smallint", True),
        ("end_month", "smallint", True), ("end_day", "smallint", True),
        ("note_ar", "text", False), ("note_en", "text", False),
    ],
    # Further reading for the advisor's search_library tool (research merge step 6;
    # migration 20261218000026_research_library.sql). A reference, never a recommendation.
    # crop_ids: crop ids separated by ";" (empty = general). open_access: yes, no or partial.
    "research_library.csv": [
        ("id", "text", True), ("title", "text", True), ("authors", "text", False), ("year", "int", False),
        ("journal", "text", False), ("doi", "text", False), ("url", "text", False), ("topic_ar", "text", False),
        ("crop_ids", "text", False), ("country_ar", "text", False), ("open_access", "text", False),
        ("note_ar", "text", False),
    ],
    # Innovative practices (item 6 of docs/reviews/2026-12-18_videos_and_description.md;
    # migration 20261219000028_innovative_practices.sql). Qualitative guidance only: no
    # quantities. kind: one of PRACTICE_KINDS. crop_ids: crop ids separated by ";".
    "innovative_practices.csv": [
        ("id", "text", True), ("kind", "text", True), ("title_ar", "text", True), ("title_en", "text", True),
        ("summary_ar", "text", True), ("summary_en", "text", True),
        ("benefits_ar", "text", False), ("benefits_en", "text", False),
        ("cautions_ar", "text", False), ("cautions_en", "text", False), ("crop_ids", "text", False),
    ],
}

PRACTICE_KINDS = ["intercropping", "oasis_layers", "rotation", "companion", "hydroponics"]

FILES = ["sources.csv", "governorates.csv", "wilayats.csv", "crops.csv", "crop_requirements.csv", "crop_stages.csv",
         "crop_kc_monthly.csv", "crop_water_params.csv", "crop_field_trials.csv",
         "banned_pesticides.csv", "crop_nutrient_uptake.csv", "tree_nutrient_rates.csv", "fertilizer_products.csv",
         "soil_test_classes.csv", "nutrient_recovery.csv", "omani_crop_production.csv",
         "pests.csv", "crop_pests.csv", "crop_planting_windows.csv", "crop_chill.csv",
         "research_library.csv", "innovative_practices.csv"]

META_SPEC = [
    ("status", "enum:STATUSES", True), ("source_id", "text", True), ("source_page", "text", False),
    ("reviewed_by", "text", False), ("reviewed_at", "text", False),
]
for _f in FILES[1:]:
    COLUMNS[_f] = COLUMNS[_f] + META_SPEC

ENUMS = {
    "STATUSES": STATUSES, "CATEGORIES": CATEGORIES, "LIFECYCLES": LIFECYCLES,
    "SOURCE_TYPES": SOURCE_TYPES, "STAGES": STAGES, "TEXTURES": TEXTURES,
    "PEST_KINDS": PEST_KINDS, "REFERRALS": REFERRALS,
}
