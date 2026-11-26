-- ============================================================
-- no.196 snapo（L1 全件取得）
--
-- test_spec_validation_oracle_candidates の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- エクスポート時点の、対象ごとの観測対象の候補を固定したスナップショット。
-- 検証（ng_oracle_candidate）は v_oracle_observation を再計算せず、この表を参照する。
-- これにより、AIが見た候補と検証が使う候補が必ず一致する。
-- ============================================================

CREATE VIEW IF NOT EXISTS snapo AS
SELECT
    targetId,
    observationId,
    exportedAt
FROM test_spec_validation_oracle_candidates
;
