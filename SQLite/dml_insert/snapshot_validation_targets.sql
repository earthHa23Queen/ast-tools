-- ============================================================
-- no.47 snapshot_validation_targets
--
-- エクスポート時点のテスト対象を、スナップショットとして固定する。
-- exportAiInput.sh から、AI入力の出力と同時に実行する。
--
-- 検証（ng_target）は、この表に無い targetId が
-- テスト仕様書に現れていないかを確認する。
-- ============================================================

DELETE FROM test_spec_validation_targets;

INSERT INTO test_spec_validation_targets (targetId, exportedAt)
SELECT DISTINCT
    t.targetId,
    datetime('now', 'localtime')
FROM ex_target t
;
