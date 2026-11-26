-- ============================================================
-- no.14 create_mirror_y_axis_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 列の並びは mirror_y_axis.csv（V2）のヘッダと完全に一致させること。
-- ============================================================

CREATE TABLE IF NOT EXISTS mirror_y_axis_tmp (
    n        TEXT,
    root_id  TEXT,
    y_id     TEXT,
    y_name   TEXT,
    logic    TEXT
);
