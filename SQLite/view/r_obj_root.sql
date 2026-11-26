-- ============================================================
-- no.80 r_obj_root（L2 特殊行の抽出）
--
-- 型の式の根（position = 'ROOT'）を抽出する。
-- 型の式1つにつき必ず1行あるため、
-- 「値1件につき1行」の集合として使える。
--
-- 所有者
--   field     … クラス・record のフィールド
--   parameter … メソッド・コンストラクタの引数
--   return    … メソッドの戻り値（コンストラクタは対象外）
--
-- typeState
--   RESOLVED     … lang_data_models に定義がある
--   PROJECT_TYPE … 解析対象内の型（typeFqn で r_type_def と結合できる）
--   UNRESOLVED   … 型変数・ワイルドカード・解析対象外の型
--   PARSE_ERROR  … 型の式を解析できなかった
--
-- 型引数の入れ子（List<Map<String, Object>> の内側）は
-- r_obj_child が持つ。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_obj_root AS
SELECT
    rootId,
    nodeId,
    filePath,
    className,
    methodName,
    process1,
    ownerKind,
    ownerName,
    argIndex,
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
WHERE position = 'ROOT'
;
