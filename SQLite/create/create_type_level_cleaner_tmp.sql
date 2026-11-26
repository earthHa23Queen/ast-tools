-- ============================================================
-- no.8 create_type_level_cleaner_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 型変換は dml_insert/data_tmp_to_type_level_cleaner.sql で行う。
-- 列の並びは type_level_cleaner.csv のヘッダと完全に一致させること。
-- ============================================================

DROP TABLE IF EXISTS type_level_cleaner_tmp;

CREATE TABLE type_level_cleaner_tmp (
    n              TEXT,
    filePath       TEXT,
    typeName       TEXT,
    packageName    TEXT,
    outerTypeName  TEXT,
    fqn            TEXT,
    typeKind       TEXT,
    refKind        TEXT,
    refIndex       TEXT,
    refName        TEXT,
    refFqn         TEXT,
    constantCount  TEXT
);
