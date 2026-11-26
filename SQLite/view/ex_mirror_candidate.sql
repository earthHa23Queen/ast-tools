-- ============================================================
-- no.123 ex_mirror_candidate（L6 エクスポート）
--
-- AI へ渡す X / Y / Z の候補。軸ごとの縦持ち（1行 = 入力 × 軸 × 観点）。
-- エクスポート時点の候補の正本であり、
-- snapshot_validation_candidates.sql と ex_ai_input の元になる
-- （AI が見た候補と、検証が使う候補を一致させるため）。
--
-- 内容は v_axis_input と同じ。列の意味は v_axis_input.sql を参照。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_mirror_candidate AS
SELECT
    inputKey,
    targetId,
    convModel,
    axis,
    mirrorId,
    name,
    x_leaf_id,
    z_kind,
    z_group_id,
    origin,
    pair,
    y_basis,
    y_min,
    y_max
FROM v_axis_input
;
