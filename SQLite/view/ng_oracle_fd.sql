-- ============================================================
-- no.212 ng_oracle_fd（L5 検証）
--
-- AI が書いた判定（v_oracle_judgment）の FAIL の関係（FailureDiscrimination）が、
-- Expected の関係の反対の関係（opposite_id）になっているかを検査する。0件が期待値。
--
-- FAIL の関係は、すべての行で Expected の関係の opposite_id に限る（2026-10-02 決定）。
--
-- 値が欠けている箇所（NULL）は、ここでは検査しない（ng_oracle_format が検出する）。
-- Expected の列に関係でない ID が書かれている場合も、ここでは検査しない
-- （ng_oracle_vocab が検出する）。
--
-- 出力は「ケース × 判定（seq）」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_oracle_fd AS
SELECT
    j.caseNo,
    j.targetId,
    j.seq || '. Expected=' || j.expectedRelationId ||
        ' FAIL=' || j.failureRelationId ||
        '（反対の関係は ' || r.opposite_id || '）' AS detail
FROM v_oracle_judgment j
JOIN r_ovoc_relation r
    ON r.vocab_id = j.expectedRelationId
WHERE j.failureRelationId IS NOT NULL
  AND j.failureRelationId IS NOT r.opposite_id
;
