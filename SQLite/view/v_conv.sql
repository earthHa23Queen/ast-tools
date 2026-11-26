-- ============================================================
-- no.93 v_conv（L4a 入力の確定）
--
-- 型の式の根から convModel を確定する。
--
-- Cleaner が既に convModel と typeState を算出しているため、
-- ここでは対象言語での絞り込みと、解析対象内の型の補完を行う。
--
-- typeState
--   RESOLVED     … lang_data_models に定義がある
--   PROJECT_TYPE … 解析対象内の型。v_type と fqn で結合できる
--   UNRESOLVED   … 型変数（T）・ワイルドカード・解析対象外の型
--   PARSE_ERROR  … 型の式を解析できなかった
--
-- isGeneratable
--   テストデータを生成できる型かどうか。
--   UNRESOLVED と PARSE_ERROR は生成できない。
--   PROJECT_TYPE のうち、enum は列挙子から、
--   それ以外は DTO として展開してから生成する。
--
-- 注意
--   UNRESOLVED を推測で解決しない。型変数を具体型へ当てはめると、
--   実際には成立しないテストが作られる。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_conv AS
SELECT
    o.rootId,
    o.nodeId,
    o.filePath,
    o.className,
    o.methodName,
    o.process1,
    o.ownerKind,
    o.ownerName,
    o.argIndex,
    o.rawType,
    o.baseType,
    o.typeSimpleName,
    o.typeFqn,
    o.convModel,
    o.typeState,
    o.isArray,
    o.arrayDepth,
    o.isVarArgs,

    t.typeKind,
    t.isRecord,
    t.isEnum,

    CASE
        WHEN o.typeState IN ('UNRESOLVED', 'PARSE_ERROR') THEN 0
        ELSE 1
    END AS isGeneratable,

    CASE
        WHEN o.typeState = 'PROJECT_TYPE' AND t.typeKind = 'ENUM' THEN 'ENUM'
        WHEN o.typeState = 'PROJECT_TYPE'                         THEN 'DTO'
        WHEN o.typeState = 'RESOLVED'                             THEN 'PRIMITIVE'
        ELSE 'UNKNOWN'
    END AS generationKind
FROM r_obj_root o
LEFT JOIN v_type t
    ON t.fqn = o.typeFqn
   AND o.typeFqn <> '-'
;
