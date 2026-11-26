-- ============================================================
-- no.204 v_oracle_text（L4b 判定の確定）
--
-- 確定値（v_oracle_effective）から、テスト仕様書の3列の文字列を組み直す。
-- 書式は取り込みと同じ「n. ID」の改行区切り（seq の順）。
--   1. return_value
--   2. input_rejection
--
-- changeKind が 除外 の行は含めない。
-- 行頭の番号 n は、seq の順に 1 から振り直したもの（seq の欠けを詰める）。
--
-- 要不要
--   そのケースの判定がすべて SQL の確定（decidedBy = SQL）なら 要、AI の判定が1つでもあれば 不明。
--   data_spec_to_test_spec_data.sql が test_spec_data の 要不要 に入れる。
-- 値が欠けている箇所（AI の書式の崩れ）は '-' で埋め、3列の行の並びをそろえる
-- （崩れ自体は ng_oracle_format が検出する）。
--
-- ex_test_spec_oracle が素通しし、data_spec_to_test_spec_data.sql が test_spec_data の3列と要不要をこの値で UPDATE する。
-- 判定が1つも無いケースは、このビューに行が無い（data_spec_to_test_spec_data.sql が3列を '-'、要不要を 不明 にする）。
-- s_test_spec.sql は spec_data をそのまま出す。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_oracle_text AS
SELECT
    e.caseNo,
    GROUP_CONCAT(e.rn || '. ' || COALESCE(e.observationId, '-'), char(10))      AS Observation,
    GROUP_CONCAT(e.rn || '. ' || COALESCE(e.expectedRelationId, '-'), char(10)) AS Expected,
    GROUP_CONCAT(e.rn || '. ' || COALESCE(e.failureRelationId, '-'), char(10))  AS FailureDiscrimination,
    CASE WHEN SUM(e.decidedBy = 'AI') = 0 THEN '要' ELSE '不明' END             AS 要不要
FROM (
    SELECT
        caseNo,
        seq,
        ROW_NUMBER() OVER (PARTITION BY caseNo ORDER BY seq) AS rn,
        observationId,
        expectedRelationId,
        failureRelationId,
        decidedBy
    FROM v_oracle_effective
    WHERE changeKind <> '除外'
    ORDER BY caseNo, seq
) e
GROUP BY e.caseNo
;
