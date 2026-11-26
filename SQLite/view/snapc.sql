-- ============================================================
-- no.62 snapc（L1 全件取得）
--
-- test_spec_validation_candidates の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
-- origin は axis = 'X' のときの経路（X経路 / Z経路）。
--
-- エクスポート時点のX/Y/Z候補を固定したスナップショット。
-- 検証は v_axis_* を再計算せず、この表を参照する。
-- これにより、AIが見た候補と検証が使う候補が必ず一致する。
-- ============================================================

CREATE VIEW IF NOT EXISTS snapc AS
SELECT
    targetId,
    axis,
    mirrorId,
    x_leaf_id,
    z_kind,
    conv_model,
    input_count,
    origin,
    exportedAt
FROM test_spec_validation_candidates
;
