-- ============================================================
-- no.161 snapi（L1 全件取得）
--
-- test_spec_validation_inputs の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- エクスポート時点の候補を、入力（inputKey）単位で固定したスナップショット。
-- ケースの X / Y / Z が同じ入力の候補に含まれるか（v_case_target）に使う。
-- ============================================================

CREATE VIEW IF NOT EXISTS snapi AS
SELECT
    inputKey,
    targetId,
    convModel,
    axis,
    mirrorId,
    x_leaf_id,
    z_kind,
    origin,
    y_basis,
    y_min,
    y_max,
    exportedAt
FROM test_spec_validation_inputs
;
