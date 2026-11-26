-- ============================================================
-- no.98 v_type_tree_1（L4a 入力の確定）
--
-- 型ツリー 深さ1。引数の型の式の根。DTO 展開の起点。
--
-- 型ツリーの考え方
--   引数1件を根とし、その値を作るために必要なノードを木として展開する。
--   再帰CTEは使わず、深さごとに1つのビューを作り、深さ n+1 が
--   深さ n を参照する（v_type_tree_1 〜 v_type_tree_8）。
--
--   深さ n+1 のノードは、次の2つの和。
--     (a) 型の式の子   … List<Foo> の Foo、Map の KEY / VALUE、配列の要素
--                        （r_obj_child を parentNodeId で辿る）
--     (b) DTO のフィールド … 親が DTO（PROJECT_TYPE かつ enum 以外）のとき、
--                        その型のフィールド（v_field を辿る）
--
-- 対象
--   ownerKind = 'parameter' の根のみ。
--   戻り値（return）は入力ではないため展開しない。
--   フィールドは v_field が単独で持つため、根にはしない
--   （DTO のフィールドは (b) で展開される）。
--
-- 列（v_type_tree_1〜8 で共通）
--   inputKey      … 根となる引数の inputKey（v_arg と同じ構成）
--   path          … 根からの位置。根は '$'
--                   型の式の子は '/' + position + positionIndex（例: $/TYPE_ARG1）
--                   DTO のフィールドは '.' + フィールド名（例: $.address）
--   parentPath    … 親の path。根は '-'
--   depth         … 深さ（根を 1 とする）
--   nodeKind      … ROOT / TYPE_ARG / KEY / VALUE / ELEMENT / FIELD
--   rootId,nodeId … object_level_cleaner 上のノード
--   valueName     … 根は引数名、FIELD はフィールド名。それ以外は '-'
--   dataPath      … Data Instruction の dataId の接尾辞（根は ''）。深さ2以降で伸びる
--   fieldInputKey … FIELD の場合は v_field.inputKey（境界値・null可否の参照用）
--                   それ以外は '-'
-- ============================================================

CREATE VIEW IF NOT EXISTS v_type_tree_1 AS
SELECT
    c.filePath || '#' || c.className || '#' || c.process1 || '#arg#' || c.argIndex AS inputKey,
    '$' AS path,
    '-' AS parentPath,
    1 AS depth,
    'ROOT' AS nodeKind,
    c.rootId,
    c.nodeId,
    c.ownerName AS valueName,
    '-' AS fieldInputKey,
    c.rawType,
    c.baseType,
    c.typeSimpleName,
    c.typeFqn,
    c.convModel,
    c.typeState,
    c.isArray,
    c.arrayDepth,
    c.typeKind,
    c.generationKind,
    c.isGeneratable,
    '' AS dataPath
FROM v_conv c
WHERE c.ownerKind = 'parameter'
;
