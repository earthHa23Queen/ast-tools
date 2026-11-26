-- ============================================================
-- no.205 ex_oracle_candidate（L6 エクスポート）
--
-- 対象ごとの観測対象の候補（縦持ち）。v_oracle_observation を素通しする。
-- スナップショット test_spec_validation_oracle_candidates（snapo）の元になる
-- （snapshot_validation_oracle_candidates.sql が、エクスポート時に投入する）。
--
-- AI に渡す ex_ai_oracle_input と同じ v_oracle_observation から作るため、
-- AI が見た候補と検証が使う候補は一致する（ex_mirror_candidate と同じ役割）。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_oracle_candidate AS
SELECT
    targetId,
    observationId
FROM v_oracle_observation
;
