-- ============================================================
-- no.197 r_ovoc_observation（L2 特殊行の抽出）
--
-- オラクルの語彙のうち、観測対象（vocab_type = 'OBSERVATION'）を抽出する。
--
-- unit_test_use
--   USE              … 単体テストで使う
--   INTEGRATION_ONLY … 結合テスト以降で使う（単体テストでは使わない）
--   MERGED           … ほかの語彙に統合済み（使わない）
-- 絞り込みは、使う側（v_oracle_observation / ng_oracle_vocab）が行う。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_ovoc_observation AS
SELECT
    n,
    vocab_id,
    vocab_name,
    needs_second_run,
    unit_test_use
FROM ovoc
WHERE vocab_type = 'OBSERVATION'
;
