-- ============================================================
-- no.220 ex_oracle_uniform（L6 エクスポート）
--
-- 入力条件の違いが結果に現れやすい組のケースどうしで、オラクルの判定が同じものの一覧。
-- v_oracle_uniform を素通しする。ng ではない（記録）。
-- refreshValidation.sh が s_oracle_uniform.sql で test_spec_oracle_uniform.csv に出力する。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_oracle_uniform AS
SELECT
    pairKind,
    targetId,
    caseNoA,
    caseNoB,
    countA,
    countB,
    Observation,
    Expected
FROM v_oracle_uniform
;
