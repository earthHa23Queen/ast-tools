-- ============================================================
-- no.186 create_test_spec_validation_oracle_candidates
--
-- エクスポート時点の、対象ごとの観測対象の候補を固定したスナップショット。
--
-- 検証（ng_oracle_candidate）は、候補を再計算せず、この表（snapo 経由）を参照する。
-- AI が見た候補（ai_oracle_candidate.csv）と、検証が使う候補が必ず一致する。
--
-- 関係が許されるかどうかは、メソッドに依存せず、マスタ
-- （oracle_observation_relation）だけで決まるため、
-- スナップショットは（対象, 観測対象）の単位で持つ。
--
-- 投入は dml_insert/snapshot_validation_oracle_candidates.sql。
-- エクスポート（exportAiInput.sh）と同時に、DELETE 後 INSERT する。
-- ============================================================

DROP TABLE IF EXISTS test_spec_validation_oracle_candidates;

CREATE TABLE test_spec_validation_oracle_candidates (
    targetId       TEXT NOT NULL,
    observationId  TEXT NOT NULL,  -- oracle_vocabulary.vocab_id（OBSERVATION）
    exportedAt     TEXT NOT NULL DEFAULT '-',  -- エクスポート日時

    PRIMARY KEY (targetId, observationId)
);
