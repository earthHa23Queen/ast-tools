-- ============================================================
-- no.207 ex_oracle_override（L6 エクスポート）
--
-- オラクルの書き換えの記録。v_oracle_effective のうち、changeKind が なし 以外の行
-- （置換 / 追加 / 除外 / FAIL修正）を出す。
-- 出力: test_spec_oracle_override.csv（refreshValidation.sh。s_oracle_override.sql）
--
-- ng ではない。SQL が自分で正しい値を決めた行である。
-- AI が書いた値と SQL の値を並べ、エビデンス（書き換えの記録）として残す。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_oracle_override AS
SELECT
    caseNo,
    targetId,
    seq,
    changeKind,
    observationId,
    aiExpectedRelationId,
    aiFailureRelationId,
    expectedRelationId AS sqlExpectedRelationId,
    failureRelationId  AS sqlFailureRelationId,
    basis
FROM v_oracle_effective
WHERE changeKind <> 'なし'
;
