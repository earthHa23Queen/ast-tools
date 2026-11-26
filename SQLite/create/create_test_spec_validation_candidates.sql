-- ============================================================
-- no.28 create_test_spec_validation_candidates
--
-- エクスポート時点のX/Y/Z候補を固定したスナップショット。
--
-- 検証（ng_x / ng_y / ng_z / ng_y_coverage / ng_z_kind / ng_quota）は、
-- 候補を再計算せず、この表を参照する。
--
-- 理由
--   ・AIが見た候補と、検証が使う候補が必ず一致する
--     （カタログを途中で変更しても検証結果がぶれない）
--   ・検証のたびに候補の計算が再実行されることを避ける
--
-- 投入は dml_insert/snapshot_validation_candidates.sql。
-- エクスポート（exportAiInput.sh）と同時に、DELETE 後 INSERT する。
--
-- 軸を axis 列で表す縦持ちとする。
-- x_leaf_id と z_kind は、quota や判断型Zの検証で必要になるため保持する。
-- ============================================================

DROP TABLE IF EXISTS test_spec_validation_candidates;

CREATE TABLE test_spec_validation_candidates (
    targetId    TEXT NOT NULL,
    axis        TEXT NOT NULL CHECK (axis IN ('X', 'Y', 'Z')),
    mirrorId    TEXT NOT NULL,   -- x_id / y_id / z_id

    x_leaf_id   TEXT NOT NULL DEFAULT '-',  -- axis='X' のときの leaf。本数の検証に使う
    z_kind      TEXT NOT NULL DEFAULT '-',  -- axis='Z' のときの区分
    conv_model  TEXT NOT NULL DEFAULT '-',  -- axis='X' のときの入力の convModel。quota の検証に使う
    input_count INTEGER NOT NULL DEFAULT 0, -- axis='X' のとき、同じ対象で同じ convModel の入力の数
    origin      TEXT NOT NULL DEFAULT '-',  -- axis='X' のときの経路（X経路 / Z経路）
    exportedAt  TEXT NOT NULL DEFAULT '-',  -- エクスポート日時

    PRIMARY KEY (targetId, axis, mirrorId)
);
