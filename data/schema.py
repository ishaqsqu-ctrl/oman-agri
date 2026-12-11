"""Column specs per CSV file. Headers equal DB column names
(supabase/migrations/20261103000001_core_knowledge.sql, 20261104000003_crop_kc_monthly.sql,
20261130000006_farms.sql, 20261130000007_crop_field_trials.sql)."""

STATUSES = ("draft", "reviewed", "published")
CATEGORIES = ("vegetable", "fruit", "legume", "cereal", "forage", "ornamental", "medicinal_aromatic", "tree")
LIFECYCLES = ("annual", "perennial", "tree")
SOURCE_TYPES = ("ministry", "university", "fao", "peer_reviewed", "dataset", "other")
STAGES = ("initial", "development", "mid", "late")
TEXTURES = ("sand", "loam", "clay")

META = ["status", "source_id", "source_page", "reviewed_by", "reviewed_at"]

# kind: text | int (int4) | smallint (int2) | num | enum:<NAME> | enums:<NAME> (pipe-separated array)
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
    ],
    # Unfamiliar crops needing Omani field trials (SPEC §4), migration 20261130000007_crop_field_trials.sql.
    "crop_field_trials.csv": [("crop_id", "text", True), ("note_ar", "text", False), ("note_en", "text", False)],
    # Prohibited pesticides, Ministerial Decision 160/2023 List A (migration 20261211000009_banned_pesticides.sql).
    "banned_pesticides.csv": [
        ("seq", "int", True), ("common_name", "text", True), ("use_ar", "text", False), ("use_codes", "text", False),
        ("trade_examples", "text", False), ("cas_rn", "text", False),
    ],
}

FILES = ["sources.csv", "governorates.csv", "wilayats.csv", "crops.csv", "crop_requirements.csv", "crop_stages.csv",
         "crop_kc_monthly.csv", "crop_water_params.csv", "crop_field_trials.csv",
         "banned_pesticides.csv"]

META_SPEC = [
    ("status", "enum:STATUSES", True), ("source_id", "text", True), ("source_page", "text", False),
    ("reviewed_by", "text", False), ("reviewed_at", "text", False),
]
for _f in FILES[1:]:
    COLUMNS[_f] = COLUMNS[_f] + META_SPEC

ENUMS = {
    "STATUSES": STATUSES, "CATEGORIES": CATEGORIES, "LIFECYCLES": LIFECYCLES,
    "SOURCE_TYPES": SOURCE_TYPES, "STAGES": STAGES, "TEXTURES": TEXTURES,
}
