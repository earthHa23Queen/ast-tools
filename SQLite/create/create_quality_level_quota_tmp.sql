-- ============================================================
-- no.22 create_quality_level_quota_tmp（CSV取込用の一時表。全列 TEXT）
-- ============================================================

CREATE TABLE IF NOT EXISTS quality_level_quota_tmp (
    n              TEXT,
    quality_level  TEXT,
    conv_model     TEXT,
    quality_id     TEXT,
    quota          TEXT,
    memo           TEXT
);
