-- ============================================================
-- no.16 create_mirror_z_axis_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 列の並びは mirror_z_axis.csv（V2）のヘッダと完全に一致させること。
-- z_kind を追加したため、カタログCSV側にも同じ位置に列が必要。
-- ============================================================

CREATE TABLE IF NOT EXISTS mirror_z_axis_tmp (
    n            TEXT,
    category_id  TEXT,
    group_id     TEXT,
    z_type       TEXT,
    z_name       TEXT,
    z_id         TEXT,
    z_kind       TEXT,
    variants     TEXT
);
