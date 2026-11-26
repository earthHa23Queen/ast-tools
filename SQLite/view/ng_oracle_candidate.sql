-- ============================================================
-- no.211 ng_oracle_candidate（L5 検証）
--
-- AI が書いた判定（v_oracle_judgment）が、候補と組み合わせのマスタに合っているかを検査する。
-- 0件が期待値。
--
-- 検出する理由
--   候補に無い観測対象       … その対象の候補（スナップショット snapo）に無い観測対象
--   許されない関係(Expected) … (観測対象, Expected の関係) が組み合わせのマスタ（oobsrel）に無い
--   許されない関係(FAIL)     … (観測対象, FAIL の関係) が組み合わせのマスタに無い
--
-- 候補の照合は、現在の候補を再計算せず、エクスポート時点のスナップショットだけを参照する
-- （AI が見た候補と、検証が使う候補が一致する）。
-- 値が欠けている箇所（NULL）は、ここでは検査しない（ng_oracle_format が検出する）。
--
-- 出力は「ケース × 判定（seq）× 理由」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_oracle_candidate AS
WITH j AS (
    SELECT
        caseNo,
        targetId,
        seq,
        observationId,
        expectedRelationId,
        failureRelationId
    FROM v_oracle_judgment
    WHERE observationId IS NOT NULL
)
SELECT
    j.caseNo,
    j.targetId,
    '候補に無い観測対象' AS reason,
    j.seq || '. ' || j.observationId AS detail
FROM j
WHERE NOT EXISTS (
    SELECT 1
    FROM snapo o
    WHERE o.targetId = j.targetId
      AND o.observationId = j.observationId
)

UNION ALL

SELECT
    j.caseNo,
    j.targetId,
    '許されない関係(Expected)' AS reason,
    j.seq || '. ' || j.observationId || ' × ' || j.expectedRelationId AS detail
FROM j
WHERE j.expectedRelationId IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM oobsrel r
      WHERE r.observation_id = j.observationId
        AND r.relation_id = j.expectedRelationId
  )

UNION ALL

SELECT
    j.caseNo,
    j.targetId,
    '許されない関係(FAIL)' AS reason,
    j.seq || '. ' || j.observationId || ' × ' || j.failureRelationId AS detail
FROM j
WHERE j.failureRelationId IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM oobsrel r
      WHERE r.observation_id = j.observationId
        AND r.relation_id = j.failureRelationId
  )
;
