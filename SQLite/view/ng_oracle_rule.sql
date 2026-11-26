-- ============================================================
-- no.213 ng_oracle_rule（L5 検証）
--
-- AI が書いた判定（v_oracle_judgment）が、オラクルの制約を満たしているかを、ケース単位で検査する。
-- 0件が期待値。
--
-- 検出する理由
--   判定なし             … 判定が1つも無いケース（R3：SUT を観測する判定を1つ以上持つ）。
--                          3列がすべて '-'、またはすべて分解できなかったケース
--   戻り値の型の性質だけ … 判定が return_type_property だけのケース
--                          （型の性質は、単独の判定としては不可）
--
-- AI が書いた値を検査する。SQL が確定で追加する入力拒否の判定（v_oracle_effective）は数えない。
--
-- 出力は「ケース × 理由」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_oracle_rule AS
WITH j AS (
    SELECT
        caseNo,
        COUNT(*) AS judgmentCount,
        SUM(COALESCE(observationId, '-') <> 'return_type_property') AS otherCount
    FROM v_oracle_judgment
    GROUP BY caseNo
)
SELECT
    s.CaseNo   AS caseNo,
    s.targetId AS targetId,
    CASE
        WHEN j.caseNo IS NULL THEN '判定なし'
        ELSE '戻り値の型の性質だけ'
    END AS reason
FROM spec_data s
LEFT JOIN j
    ON j.caseNo = s.CaseNo
WHERE j.caseNo IS NULL
   OR j.otherCount = 0
;
