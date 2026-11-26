-- ============================================================
-- no.221 s_oracle_uniform
--
-- 入力条件の違いが結果に現れやすい組で、オラクルの判定が同じものの一覧のエクスポート。
-- 実行: refreshValidation.sh
-- 出力: test_spec_oracle_uniform.csv（ng ではない。仕様書を作り直すかの判断材料）
--
-- 並びは 組 → targetId → caseNoA の順に固定する。
-- ============================================================

SELECT *
FROM ex_oracle_uniform
ORDER BY
    pairKind,
    targetId,
    caseNoA
;
