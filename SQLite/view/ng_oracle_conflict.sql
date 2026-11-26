-- ============================================================
-- no.218 ng_oracle_conflict（L5 検証）
--
-- AI が書いた判定（v_oracle_judgment）のうち、同じケースの例外（exception）の判定どうしが
-- 両立しないものを検出する。0件が期待値。
--
-- 1回の実行で、例外は「起きる（1つ）」か「起きない」かのどちらかである。
--   ・発生する（occurs / occurs_class）と、発生しない（not_occurs）が同じケースに並ぶ
--     … どちらかが必ず FAIL する（恒偽）
--   ・発生する（occurs / occurs_class）が2件以上ある
--     … 違う例外なら両立しない。同じなら重複
-- 「Javadoc の例外条件に当てはまる場合は例外、そうでなければ例外なし」のように、
-- ケースの入力条件で何が起きるかを決めずに、分岐を両方書いた判定がこれに当たる（2026-10-04 の試行で多数）。
--
-- 値が欠けている箇所（NULL）は、ここでは検査しない（ng_oracle_format が検出する）。
--
-- 出力は「ケース」。detail に、該当する判定の番号と関係を並べる。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_oracle_conflict AS
WITH k AS (
    SELECT
        caseNo,
        targetId,
        seq,
        expectedRelationId,
        CASE
            WHEN expectedRelationId IN ('occurs', 'occurs_class') THEN 1
            ELSE 0
        END AS isOccurs,
        CASE
            WHEN expectedRelationId = 'not_occurs' THEN 1
            ELSE 0
        END AS isNotOccurs
    FROM v_oracle_judgment
    WHERE observationId = 'exception'
      AND expectedRelationId IN ('occurs', 'occurs_class', 'not_occurs')
)
SELECT
    caseNo,
    targetId,
    'exception: ' || GROUP_CONCAT(seq || '. ' || expectedRelationId, ' / ') AS detail
FROM k
GROUP BY
    caseNo,
    targetId
HAVING (SUM(isOccurs) > 0 AND SUM(isNotOccurs) > 0)
    OR SUM(isOccurs) > 1
;
