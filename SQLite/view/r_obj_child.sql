-- ============================================================
-- no.81 r_obj_child（L2 特殊行の抽出）
--
-- 型の式の子ノード（position <> 'ROOT'）を抽出する。
-- 型引数の入れ子・配列の要素・可変長引数の要素が対象。
--
-- position の意味
--   TYPE_ARG … 型引数（Map 以外）
--   KEY      … Map の第1型引数
--   VALUE    … Map の第2型引数
--   ELEMENT  … 配列・可変長引数の要素
--
-- positionIndex は、同じ親の中での順序（1始まり）。
--
-- 用途
--   型ツリーの展開（v_type_tree_1〜8）が、
--   parentNodeId で1段ずつ辿る際の入力となる。
--
-- 注意
--   ここでいう「子」は型の式の内側であり、DTOのフィールドではない。
--   DTOのフィールドへの展開は、typeState = 'PROJECT_TYPE' のノードから
--   r_field を辿ることで行う（v_type_tree_2 以降）。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_obj_child AS
SELECT
    rootId,
    nodeId,
    parentNodeId,
    depth,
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
    typeUseAnnotationsRaw
FROM olc
WHERE position <> 'ROOT'
;
