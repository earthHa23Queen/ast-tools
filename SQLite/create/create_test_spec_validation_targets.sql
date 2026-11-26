-- ============================================================
-- no.29 create_test_spec_validation_targets
--
-- エクスポート時点のテスト対象を固定したスナップショット。
--
-- 検証（ng_target）は、この表に無い targetId が
-- テスト仕様書に現れていないかを確認する。
--
-- 投入は dml_insert/snapshot_validation_targets.sql。
-- エクスポート（exportAiInput.sh）と同時に、DELETE 後 INSERT する。
-- ============================================================

DROP TABLE IF EXISTS test_spec_validation_targets;

CREATE TABLE test_spec_validation_targets (
    targetId    TEXT PRIMARY KEY,
    exportedAt  TEXT NOT NULL DEFAULT '-'
);
