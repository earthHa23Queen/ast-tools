-- ============================================================
-- no.191 snapshot_validation_oracle_candidates
--
-- エクスポート時点の、対象ごとの観測対象の候補を、スナップショットとして固定する。
-- exportAiInput.sh から、AI入力の出力と同時に実行する
-- （対象 → 候補（X/Y/Z）→ 観測対象の候補 の順）。
--
-- AI に渡す ai_oracle_candidate.csv（ex_ai_oracle_input）と、
-- この表の元（ex_oracle_candidate）は、同じ v_oracle_observation から作られる。
-- 検証（ng_oracle_candidate）は、候補を再計算せず、この表（snapo）を参照する。
-- ============================================================

DELETE FROM test_spec_validation_oracle_candidates;

INSERT INTO test_spec_validation_oracle_candidates (targetId, observationId, exportedAt)
SELECT DISTINCT
    c.targetId,
    c.observationId,
    datetime('now', 'localtime')
FROM ex_oracle_candidate c
;
