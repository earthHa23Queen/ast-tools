-- ============================================================
-- no.52 olc（L1 全件取得）
--
-- object_level_cleaner の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- 型の式を木に展開したもの。
--   rootId       : 型の式1つにつき1つ
--   parentNodeId : 親ノード。根は -1
--   position     : ROOT / TYPE_ARG / ELEMENT / KEY / VALUE
--
-- 深さ・親子関係の導出は、参照側（v_type_tree_1〜8）で行う。
-- ============================================================

CREATE VIEW IF NOT EXISTS olc AS
SELECT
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
FROM object_level_cleaner
;
