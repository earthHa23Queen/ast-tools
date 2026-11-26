-- ============================================================
-- no.10 create_object_level_cleaner_tmp
--
-- CSV取込用の一時表。全列 TEXT。
-- 型変換は dml_insert/data_tmp_to_object_level_cleaner.sql で行う。
-- 列の並びは object_level_cleaner.csv のヘッダと完全に一致させること。
-- ============================================================

DROP TABLE IF EXISTS object_level_cleaner_tmp;

CREATE TABLE object_level_cleaner_tmp (
    n                      TEXT,
    rootId                 TEXT,
    nodeId                 TEXT,
    parentNodeId           TEXT,
    depth                  TEXT,
    filePath               TEXT,
    className              TEXT,
    methodName             TEXT,
    process1               TEXT,
    ownerKind              TEXT,
    ownerName              TEXT,
    argIndex               TEXT,
    position               TEXT,
    positionIndex          TEXT,
    rawType                TEXT,
    baseType               TEXT,
    typeSimpleName         TEXT,
    typeFqn                TEXT,
    convModel              TEXT,
    typeState              TEXT,
    isArray                TEXT,
    arrayDepth             TEXT,
    isVarArgs              TEXT,
    wildcardKind           TEXT,
    typeUseAnnotationsRaw  TEXT,
    unresolvedReason       TEXT
);
