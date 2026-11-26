-- ============================================================
-- no.71 r_arg（L2 特殊行の抽出）
--
-- 引数1件につき1行。SLOT × argument の行を抽出する。
--
-- slotIndex が引数の位置（1始まり）。
-- ASTでは arg1〜20 の列番号が位置を表しており、Cleaner が行へ展開した。
-- そのため field_level 側と名前で結合する必要がなく、
-- オーバーロードでも取り違えない。
--
-- 上限
--   ASTツールの抽出上限により、21個目以降の引数は存在しない。
--
-- argTypeRaw はアノテーション・final・可変長記号を除いた型の式。
-- 型の木への展開は object_level_cleaner（olc）側が持つ。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_arg AS
SELECT
    filePath,
    className,
    methodName,
    process1,
    slotIndex AS argIndex,
    slotRaw,
    argName,
    argTypeRaw,
    argIsFinal,
    argIsVarArgs,
    argAnnotationsRaw
FROM mlc
WHERE rowType = 'SLOT'
  AND rowKind = 'argument'
;
