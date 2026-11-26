-- ============================================================
-- no.208 ex_test_spec_oracle（L6 エクスポート）
--
-- 仕様書の書き出し用の3列（確定値から組み直したもの）。v_oracle_text を素通しする。
-- s_test_spec.sql が、test_spec の3列（AI が書いた値）の代わりに出力する。
-- 要不要は、data_spec_to_test_spec_data.sql が test_spec_data へ入れるために使う。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_test_spec_oracle AS
SELECT
    caseNo,
    Observation,
    Expected,
    FailureDiscrimination,
    要不要
FROM v_oracle_text
;
