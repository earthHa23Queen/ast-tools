-- ============================================================
-- no.32 data_tmp_to_source_file_level_cleaner
--
-- 一時表から本体テーブルへ移送する。
-- 数値列は CAST し、文字列列はそのまま移す。
--
-- 旧テーブル（ast_source_file_level）では language 列を
-- v_select_lang から補っていたが、Cleaner系のテーブルでは持たない。
-- 対象言語は ast_db_config（v_config）が保持する。
-- ============================================================

INSERT INTO source_file_level_cleaner (
    n,
    appName,
    fileName,
    directoryPath,
    filePath,
    className,
    lineCount,
    methodCount,
    variableCount,
    constantCount,
    importIndex,
    importRaw,
    importName,
    isStatic,
    isWildcard,
    importTypeName,
    importMemberName
)
SELECT
    CAST(n AS integer),
    appName,
    fileName,
    directoryPath,
    filePath,
    className,
    CAST(lineCount AS integer),
    CAST(methodCount AS integer),
    CAST(variableCount AS integer),
    CAST(constantCount AS integer),
    CAST(importIndex AS integer),
    importRaw,
    importName,
    CAST(isStatic AS integer),
    CAST(isWildcard AS integer),
    importTypeName,
    importMemberName
FROM source_file_level_cleaner_tmp
ORDER BY CAST(n AS integer)
;
