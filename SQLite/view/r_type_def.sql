-- ============================================================
-- no.77 r_type_def（L2 特殊行の抽出）
--
-- 型1件につき1行。type_level_cleaner は継承関係ごとに行が増えるため、
-- DISTINCT で重複を排除する。
--
-- 注意
--   refKind = '-' で絞ると、継承関係を持つ型が漏れる。
--   必ず DISTINCT による排除を使うこと。
--
-- typeKind は既存の行から導出したもの。
--   ENUM      … enum行がある
--   RECORD    … methodType に record を含むコンストラクタ行がある
--   INTERFACE … 抽象かつ明示的な abstract が無いメソッド、または default メソッドがある
--   CLASS     … コンストラクタ行、または通常のメソッドがある
--   UNKNOWN   … 根拠が揃わない（メソッドを持たない interface など）
--
-- UNKNOWN は推測で CLASS とはしない。
-- テスト対象の選定に影響するのは INTERFACE の判定のみであり、
-- メソッドを持たない型は対象にならないため、実害は無い。
--
-- fqn は object_level_cleaner.typeFqn と等号で結合できる。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_type_def AS
SELECT DISTINCT
    filePath,
    typeName,
    packageName,
    outerTypeName,
    fqn,
    typeKind,
    constantCount
FROM tlc
;
