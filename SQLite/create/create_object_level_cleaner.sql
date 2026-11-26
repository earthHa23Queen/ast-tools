-- ============================================================
-- no.9 create_object_level_cleaner
--
-- Cleaner出力 object_level_cleaner.csv の本体テーブル。
-- 型の式（List<Map<String, Object>> など）を木に展開したもの。
--
-- 木の構造
--   rootId       : 型の式1つにつき1つ
--   nodeId       : ノードの識別子（全体で一意）
--   parentNodeId : 親ノード。根は -1
--   depth        : 根を 0 とする深さ
--   position     : ROOT / TYPE_ARG / ELEMENT / KEY / VALUE
--
--   Map の型引数は KEY / VALUE で区別する。
--   配列・可変長引数は、根をコレクションとし ELEMENT の子を持つ。
--
-- typeState
--   RESOLVED     : lang_data_models に定義がある
--   PROJECT_TYPE : 解析対象内の型（typeFqn で type_level_cleaner と結合できる）
--   UNRESOLVED   : 型変数・ワイルドカード・解析対象外の型
--   PARSE_ERROR  : 型の式を解析できなかった
--
-- unresolvedReason（末尾の列）
--   typeState = 'UNRESOLVED' の理由。typeState の値は変えない
--   （生成可否の判定が typeState = 'UNRESOLVED' に依存しているため）。
--     TYPE_VARIABLE : ASTが出力した型パラメータに一致する名前（T、E など）
--     WILDCARD      : ワイルドカード（?）
--     UNKNOWN_TYPE  : 上記以外の、特定できない型
--     '-'           : UNRESOLVED 以外
--
-- 所有者（ownerKind）は field / parameter / return。
-- field_level_cleaner.objectRootId から rootId で結合できる。
-- ============================================================

DROP TABLE IF EXISTS object_level_cleaner;

CREATE TABLE object_level_cleaner (
    n                      INTEGER NOT NULL,

    -- 木の構造
    rootId                 INTEGER NOT NULL,
    nodeId                 INTEGER NOT NULL,
    parentNodeId           INTEGER NOT NULL,  -- 根は -1
    depth                  INTEGER NOT NULL,

    -- 所有者
    filePath               TEXT    NOT NULL,
    className              TEXT    NOT NULL,
    methodName             TEXT    NOT NULL,  -- field の場合は '-'
    process1               INTEGER NOT NULL,  -- field の場合は -1
    ownerKind              TEXT    NOT NULL,  -- field / parameter / return
    ownerName              TEXT    NOT NULL,  -- 戻り値は 'return'
    argIndex               INTEGER NOT NULL,  -- 引数の位置。それ以外は -1

    -- ノードの位置
    position               TEXT    NOT NULL,  -- ROOT / TYPE_ARG / ELEMENT / KEY / VALUE
    positionIndex          INTEGER NOT NULL,  -- 同じ親の中での順序（1始まり）

    -- 型
    rawType                TEXT    NOT NULL,  -- そのノードの型の式（元の表記）
    baseType               TEXT    NOT NULL,  -- 型引数を除いた外側の型
    typeSimpleName         TEXT    NOT NULL,
    typeFqn                TEXT    NOT NULL,  -- PROJECT_TYPE の場合のみ。それ以外は '-'
    convModel              TEXT    NOT NULL,  -- lang_data_models のモデル。VOID/ENUM を含む
    typeState              TEXT    NOT NULL,  -- RESOLVED / PROJECT_TYPE / UNRESOLVED / PARSE_ERROR

    -- 修飾
    isArray                INTEGER NOT NULL,  -- 0/1
    arrayDepth             INTEGER NOT NULL,  -- 配列の次元
    isVarArgs              INTEGER NOT NULL,  -- 0/1
    wildcardKind           TEXT    NOT NULL,  -- '-' / extends / super

    -- 型に付いたアノテーション（List<@NotNull String> など）
    typeUseAnnotationsRaw  TEXT    NOT NULL,

    -- UNRESOLVED の理由
    unresolvedReason       TEXT    NOT NULL,  -- TYPE_VARIABLE / WILDCARD / UNKNOWN_TYPE / '-'

    PRIMARY KEY (n)
);
