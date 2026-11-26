-- ============================================================
-- no.36 data_tmp_to_object_level_cleaner
--
-- 一時表から本体テーブルへ移送する。
--
-- 注意
--   ・parentNodeId は根の場合 -1。そのまま CAST する。
--   ・rootId は field_level_cleaner.objectRootId と対応する。
-- ============================================================

INSERT INTO object_level_cleaner (
    n,
    rootId,
    nodeId,
    parentNodeId,
    depth,
    filePath,
    className,
    methodName,
    process1,
    ownerKind,
    ownerName,
    argIndex,
    position,
    positionIndex,
    rawType,
    baseType,
    typeSimpleName,
    typeFqn,
    convModel,
    typeState,
    isArray,
    arrayDepth,
    isVarArgs,
    wildcardKind,
    typeUseAnnotationsRaw,
    unresolvedReason
)
SELECT
    CAST(n AS integer),
    CAST(rootId AS integer),
    CAST(nodeId AS integer),
    CAST(parentNodeId AS integer),
    CAST(depth AS integer),
    filePath,
    className,
    methodName,
    CAST(process1 AS integer),
    ownerKind,
    ownerName,
    CAST(argIndex AS integer),
    position,
    CAST(positionIndex AS integer),
    rawType,
    baseType,
    typeSimpleName,
    typeFqn,
    convModel,
    typeState,
    CAST(isArray AS integer),
    CAST(arrayDepth AS integer),
    CAST(isVarArgs AS integer),
    wildcardKind,
    typeUseAnnotationsRaw,
    unresolvedReason
FROM object_level_cleaner_tmp
ORDER BY CAST(n AS integer)
;
