-- ============================================================
-- no.65 r_class（L2 特殊行の抽出）
--
-- クラス行（className <> '-'）のみを抽出する。
-- 型1件につき1行で、その型が直接持つメソッド数・変数数・定数数を持つ。
--
-- ネストした型・enum・record も、それぞれ個別のクラス行として存在する。
-- 型の種別（CLASS / INTERFACE / ENUM / RECORD）は
-- type_level_cleaner（tlc / r_type_def）側が持つ。
--
-- クラス行では import の列は使われないため、ここでは出力しない。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_class AS
SELECT DISTINCT
    filePath,
    className,
    appName,
    fileName,
    directoryPath,
    methodCount,
    variableCount,
    constantCount
FROM sfc
WHERE className <> '-'
;
