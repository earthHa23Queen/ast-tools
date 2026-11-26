-- ============================================================
-- no.6 create_field_level_cleaner_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 型変換は dml_insert/data_tmp_to_field_level_cleaner.sql で行う。
--
-- 境界値の列は、整数と小数が排他のため空文字で出力される。
-- 本体へ移送する際に、空文字を NULL へ変換すること。
-- 列の並びは field_level_cleaner.csv のヘッダと完全に一致させること。
-- ============================================================

DROP TABLE IF EXISTS field_level_cleaner_tmp;

CREATE TABLE field_level_cleaner_tmp (
    n                    TEXT,
    filePath             TEXT,
    className            TEXT,
    methodName           TEXT,
    process1             TEXT,
    argIndex             TEXT,
    fieldKind            TEXT,
    fieldName            TEXT,
    fieldType            TEXT,
    isFinal              TEXT,
    isVarArgs            TEXT,
    rawAnnotations       TEXT,
    annotationState      TEXT,
    VALUE_MIN_INT        TEXT,
    VALUE_MIN_DEC        TEXT,
    VALUE_MIN_STATE      TEXT,
    VALUE_MIN_SOURCE     TEXT,
    VALUE_MIN_INCLUSIVE  TEXT,
    VALUE_MAX_INT        TEXT,
    VALUE_MAX_DEC        TEXT,
    VALUE_MAX_STATE      TEXT,
    VALUE_MAX_SOURCE     TEXT,
    VALUE_MAX_INCLUSIVE  TEXT,
    LENGTH_MIN           TEXT,
    LENGTH_MAX           TEXT,
    LENGTH_STATE         TEXT,
    LENGTH_SOURCE        TEXT,
    SIZE_MIN             TEXT,
    SIZE_MAX             TEXT,
    SIZE_STATE           TEXT,
    SIZE_SOURCE          TEXT,
    DIGITS_INTEGER       TEXT,
    DIGITS_FRACTION      TEXT,
    DIGITS_STATE         TEXT,
    DIGITS_SOURCE        TEXT,
    NULL_RULE            TEXT,
    NULL_RULE_SOURCE     TEXT,
    HAS_GROUPS           TEXT,
    GROUPS_VALUE         TEXT,
    BIND_REQUIRED        TEXT,
    BIND_DEFAULT_VALUE   TEXT,
    objectRootId         TEXT,
    isStatic             TEXT,
    accessModifier       TEXT
);
