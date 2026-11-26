-- ============================================================
-- no.24 create_z_x_element_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 列の並びは z_x_element.csv のヘッダと完全に一致させること。
-- ============================================================

CREATE TABLE IF NOT EXISTS z_x_element_tmp (
    n                TEXT,
    z_id             TEXT,
    x_id             TEXT,
    memo             TEXT
);
