-- ============================================================
-- no.103 v_type_tree_6（L4a 入力の確定）
--
-- 型ツリー 深さ6。v_type_tree_5 の子を1段だけ展開する。
-- 列と構造は v_type_tree_1〜8 で同一（列の意味は v_type_tree_1 を参照）。
--
--   k = 1 … 型の式の子       r_obj_child を (rootId, parentNodeId) で辿る
--   k = 2 … DTO のフィールド 親の generationKind = 'DTO' のとき v_field を辿る
--
-- v_type_tree_5 は1回だけ参照する。
--   k = 1 / 2 の2通りは、UNION ALL ではなく (SELECT 1 UNION ALL SELECT 2) との
--   結合で表している。UNION ALL で書くと、下の深さのビューが2回ずつ展開され、
--   深さ8で 2^8 倍に膨らみ、SQLite のビュー展開の上限を超える。
--
-- 打ち切り
--   ast_db_config の dto_expand_depth（未設定時は 8）を超える深さは
--   出力しない。上限は 8 で固定（ビューを8枚用意している）。
--
-- dataPath
--   Data Instruction の dataId の接尾辞（根は ''）。
--   型の式の子は、KEY → {key}、VALUE → {value}、2番目以降の型引数 → [n]（n は位置。
--   Pair<A,B> の B は [2]）、それ以外（1番目の型引数 / ELEMENT）→ []、
--   DTO のフィールドは .フィールド名。例: .rows[]{key}
--   2番目以降を [n] にするのは、同じ親の型引数が同じ dataId になる衝突を避けるため。
--   1番目は [] のままなので、既存の dataId は変わらない。
--
-- 再帰する型（Node が Node を持つなど）は、この深さで止まる。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_type_tree_6 AS
SELECT
    p.inputKey,
    CASE WHEN kk.k = 1 THEN p.path || '/' || c.position || c.positionIndex
         ELSE p.path || '.' || f.valueName END AS path,
    p.path AS parentPath,
    6 AS depth,
    CASE WHEN kk.k = 1 THEN c.position ELSE 'FIELD' END AS nodeKind,
    CASE WHEN kk.k = 1 THEN c.rootId
         ELSE f.rootId END AS rootId,
    CASE WHEN kk.k = 1 THEN c.nodeId
         ELSE rc.nodeId END AS nodeId,
    CASE WHEN kk.k = 1 THEN '-'
         ELSE f.valueName END AS valueName,
    CASE WHEN kk.k = 1 THEN '-'
         ELSE f.inputKey END AS fieldInputKey,
    CASE WHEN kk.k = 1 THEN c.rawType
         ELSE f.rawType END AS rawType,
    CASE WHEN kk.k = 1 THEN c.baseType
         ELSE f.baseType END AS baseType,
    CASE WHEN kk.k = 1 THEN c.typeSimpleName
         ELSE f.typeSimpleName END AS typeSimpleName,
    CASE WHEN kk.k = 1 THEN c.typeFqn
         ELSE f.typeFqn END AS typeFqn,
    CASE WHEN kk.k = 1 THEN c.convModel
         ELSE f.convModel END AS convModel,
    CASE WHEN kk.k = 1 THEN c.typeState
         ELSE f.typeState END AS typeState,
    CASE WHEN kk.k = 1 THEN c.isArray
         ELSE f.isArray END AS isArray,
    CASE WHEN kk.k = 1 THEN c.arrayDepth
         ELSE f.arrayDepth END AS arrayDepth,
    CASE WHEN kk.k = 1 THEN t.typeKind
         ELSE f.typeKind END AS typeKind,
    CASE WHEN kk.k = 1 THEN CASE
            WHEN c.typeState = 'PROJECT_TYPE' AND t.typeKind = 'ENUM' THEN 'ENUM'
            WHEN c.typeState = 'PROJECT_TYPE'                         THEN 'DTO'
            WHEN c.typeState = 'RESOLVED'                             THEN 'PRIMITIVE'
            ELSE 'UNKNOWN'
        END
         ELSE f.generationKind END AS generationKind,
    CASE WHEN kk.k = 1 THEN CASE WHEN c.typeState IN ('UNRESOLVED', 'PARSE_ERROR') THEN 0 ELSE 1 END
         ELSE f.isGeneratable END AS isGeneratable,
    CASE WHEN kk.k = 1 THEN p.dataPath || CASE
            WHEN c.position = 'KEY'   THEN '{key}'
            WHEN c.position = 'VALUE' THEN '{value}'
            WHEN c.position = 'TYPE_ARG' AND c.positionIndex >= 2 THEN '[' || c.positionIndex || ']'
            ELSE '[]' END
         ELSE p.dataPath || '.' || f.valueName END AS dataPath
FROM v_type_tree_5 p
JOIN (SELECT 1 AS k UNION ALL SELECT 2) kk
LEFT JOIN r_obj_child c
    ON kk.k = 1
   AND c.rootId = p.rootId
   AND c.parentNodeId = p.nodeId
LEFT JOIN v_type t
    ON kk.k = 1
   AND t.fqn = c.typeFqn
   AND c.typeFqn <> '-'
LEFT JOIN v_type pt
    ON kk.k = 2
   AND p.generationKind = 'DTO'
   AND p.typeFqn <> '-'
   AND pt.fqn = p.typeFqn
LEFT JOIN v_field f
    ON kk.k = 2
   AND f.filePath = pt.filePath
   AND f.className = pt.typeName
LEFT JOIN v_conv rc
    ON kk.k = 2
   AND rc.rootId = f.rootId
WHERE 6 <= (SELECT COALESCE(CAST(config_value AS INTEGER), 8) FROM v_config WHERE config_key = 'dto_expand_depth')
  AND (
        (kk.k = 1 AND c.nodeId IS NOT NULL)
     OR (kk.k = 2 AND f.inputKey IS NOT NULL)
  )
;
