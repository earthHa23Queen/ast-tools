-- ============================================================
-- no.160 create_test_spec_validation_inputs
--
-- エクスポート時点の候補を、入力（inputKey）単位で固定したスナップショット。
--
-- test_spec_validation_candidates（対象単位）は、入力を区別しないため、
-- 「ケースの X / Y / Z が、同じ入力の候補にすべて含まれるか」（TARGET の判定）が
-- できない。この表は、その判定のために入力単位で候補を持つ。
--
-- 検証・データ指示は、候補を再計算せず、この表（snapi 経由）を参照する。
-- AI が見た候補と、判定に使う候補が必ず一致する。
--
-- 投入は dml_insert/snapshot_validation_candidates.sql。
-- test_spec_validation_candidates は、この表から集約して作る。
--
-- 軸を axis 列で表す縦持ち（1行 = 入力 × 軸 × 観点）。
-- ============================================================

DROP TABLE IF EXISTS test_spec_validation_inputs;

CREATE TABLE test_spec_validation_inputs (
    inputKey    TEXT NOT NULL,
    targetId    TEXT NOT NULL,
    convModel   TEXT NOT NULL,
    axis        TEXT NOT NULL CHECK (axis IN ('X', 'Y', 'Z')),
    mirrorId    TEXT NOT NULL,   -- x_id / y_id / z_id

    x_leaf_id   TEXT NOT NULL DEFAULT '-',  -- axis='X' のときの leaf
    z_kind      TEXT NOT NULL DEFAULT '-',  -- axis='Z' のときの区分
    origin      TEXT NOT NULL DEFAULT '-',  -- axis='X' のときの経路（X経路 / Z経路）
    y_basis     TEXT NOT NULL DEFAULT '-',  -- axis='Y' のときの根拠（確定 / 既定値 / 未解決）
    y_min       INTEGER,                    -- axis='Y' で根拠が 既定値 のときの既定の境界値
    y_max       INTEGER,
    exportedAt  TEXT NOT NULL DEFAULT '-',  -- エクスポート日時

    PRIMARY KEY (inputKey, axis, mirrorId)
);
