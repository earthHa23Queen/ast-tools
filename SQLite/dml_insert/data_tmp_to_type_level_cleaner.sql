-- ============================================================
-- no.35 data_tmp_to_type_level_cleaner
--
-- 一時表から本体テーブルへ移送する。
--
-- 型1件につき、継承関係ごとに1行が入る。
-- 型1件1行として扱う場合は、r_type_def ビューで DISTINCT を取る。
-- ============================================================

INSERT INTO type_level_cleaner (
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
)
SELECT
    CAST(n AS integer),
    filePath,
    typeName,
    packageName,
    outerTypeName,
    fqn,
    typeKind,
    refKind,
    CAST(refIndex AS integer),
    refName,
    refFqn,
    CAST(constantCount AS integer)
FROM type_level_cleaner_tmp
ORDER BY CAST(n AS integer)
;
