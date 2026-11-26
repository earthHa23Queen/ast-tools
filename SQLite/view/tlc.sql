-- ============================================================
-- no.51 tlc（L1 全件取得）
--
-- type_level_cleaner の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- 型1件につき、継承関係（extends / implements）ごとに1行を持つ。
-- 継承関係が無い型は refKind='-' の1行のみ。
-- 型1件1行として扱う場合は r_type_def を使う。
-- ============================================================

CREATE VIEW IF NOT EXISTS tlc AS
SELECT
    n,
    filePath,
    typeName,
    packageName,
    outerTypeName,
    fqn,
    typeKind,
    refKind,
    refIndex,
    refName,
    refFqn,
    constantCount
FROM type_level_cleaner
;
