-- ============================================================
-- no.222 s_oracle_guideline
--
-- テスト仕様書のうち、オラクルの3列が「根拠が無いときの目安」（仕様書生成のプロンプト 9.10）の
-- 判定だけになっているケースの件数と、全体の件数を出す。
-- 実行: refreshValidation.sh（件数の表示だけ。ファイルには出さない）
--
-- 目安だけの形（3列は取込時に確定値で UPDATE した後の spec_data のもの）
--   不明・戻り値あり … 1. return_value / 1. equals
--   不明・void       … 1. state_change / 1. equals
--   不明・コンストラクタ … 1. instance_creation / 1. is_not_null
--   正常             … 上の3つの前に 1. input_rejection / 1. not_occurs が付いたもの
-- 異常の目安（input_rejection / occurs だけ）は、表8-4 の確定でもあるため数えない。
--
-- 出力（1行）: guidelineOnly,total
-- ============================================================

SELECT
    SUM(
        CASE
            WHEN Observation || '|' || Expected IN (
                '1. return_value|1. equals',
                '1. state_change|1. equals',
                '1. instance_creation|1. is_not_null',
                '1. input_rejection' || char(10) || '2. return_value|1. not_occurs' || char(10) || '2. equals',
                '1. input_rejection' || char(10) || '2. state_change|1. not_occurs' || char(10) || '2. equals',
                '1. input_rejection' || char(10) || '2. instance_creation|1. not_occurs' || char(10) || '2. is_not_null'
            ) THEN 1
            ELSE 0
        END
    ) AS guidelineOnly,
    COUNT(*) AS total
FROM spec_data
;
