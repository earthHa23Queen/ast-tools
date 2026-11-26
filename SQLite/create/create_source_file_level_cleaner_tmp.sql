-- ============================================================
-- no.2 create_source_file_level_cleaner_tmp
--
-- CSV取込用の一時表。
-- .import で取り込むため、全列を TEXT とし、制約は付けない。
-- 型変換は dml_insert/data_tmp_to_source_file_level_cleaner.sql で行う。
-- ============================================================

DROP TABLE IF EXISTS source_file_level_cleaner_tmp;

CREATE TABLE source_file_level_cleaner_tmp (
    n                 TEXT,
    appName           TEXT,
    fileName          TEXT,
    directoryPath     TEXT,
    filePath          TEXT,
    className         TEXT,
    lineCount         TEXT,
    methodCount       TEXT,
    variableCount     TEXT,
    constantCount     TEXT,
    importIndex       TEXT,
    importRaw         TEXT,
    importName        TEXT,
    isStatic          TEXT,
    isWildcard        TEXT,
    importTypeName    TEXT,
    importMemberName  TEXT
);
