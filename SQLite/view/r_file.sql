-- ============================================================
-- no.64 r_file（L2 特殊行の抽出）
--
-- ファイル行（className = '-'）のみを抽出する。
-- Javaにはトップレベルの関数・変数・定数が存在しないため、
-- 件数の列（methodCount など）は常に 0。
-- 意味のある値は lineCount（最終行番号）のみ。
--
-- import は1要素1行で展開されているため、
-- import があるファイルは複数行になる。
-- ファイル1件1行として扱う場合は DISTINCT を取ること。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_file AS
SELECT DISTINCT
    filePath,
    appName,
    fileName,
    directoryPath,
    lineCount
FROM sfc
WHERE className = '-'
;
