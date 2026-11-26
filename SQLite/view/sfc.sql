-- ============================================================
-- no.48 sfc（L1 全件取得）
--
-- source_file_level_cleaner の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- 1ファイルにつき「ファイル行（className='-'）」が1行あり、
-- import がある場合は1要素1行で展開されている。
-- クラス行は、件数の列にのみ意味のある値が入る。
-- ============================================================

CREATE VIEW IF NOT EXISTS sfc AS
SELECT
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
FROM source_file_level_cleaner
;
