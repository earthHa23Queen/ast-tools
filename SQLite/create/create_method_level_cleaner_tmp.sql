-- ============================================================
-- no.4 create_method_level_cleaner_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 型変換は dml_insert/data_tmp_to_method_level_cleaner.sql で行う。
-- 列の並びは method_level_cleaner.csv のヘッダと完全に一致させること。
-- ============================================================

DROP TABLE IF EXISTS method_level_cleaner_tmp;

CREATE TABLE method_level_cleaner_tmp (
    n                  TEXT,
    rowType            TEXT,
    rowKind            TEXT,
    filePath           TEXT,
    className          TEXT,
    methodName         TEXT,
    process1           TEXT,
    process2           TEXT,
    process3           TEXT,
    process4           TEXT,
    process5           TEXT,
    process6           TEXT,
    process7           TEXT,
    process8           TEXT,
    process9           TEXT,
    processContent     TEXT,
    role               TEXT,
    returnType         TEXT,
    methodType         TEXT,
    accessModifier     TEXT,
    controlKind        TEXT,
    controlText        TEXT,
    controlText2       TEXT,
    controlText3       TEXT,
    catchTypeCount     TEXT,
    mtStatic           TEXT,
    mtAbstract         TEXT,
    mtSynchronized     TEXT,
    mtFinal            TEXT,
    mtRecord           TEXT,
    mtImplicit         TEXT,
    amVisibility       TEXT,
    amAbstract         TEXT,
    amDefault          TEXT,
    amNative           TEXT,
    amStrictfp         TEXT,
    unknownModifiers   TEXT,
    itemKind           TEXT,
    itemIndex          TEXT,
    itemText           TEXT,
    slotIndex          TEXT,
    slotRaw            TEXT,
    argName            TEXT,
    argTypeRaw         TEXT,
    argIsFinal         TEXT,
    argIsVarArgs       TEXT,
    argAnnotationsRaw  TEXT,
    constName          TEXT,
    constValue         TEXT,
    constValueState    TEXT,
    refKind            TEXT,
    refName            TEXT,
    enumConstName      TEXT
);
