-- ============================================================
-- no.46 snapshot_validation_candidates
--
-- エクスポート時点のX/Y/Z候補を、スナップショットとして固定する。
-- exportAiInput.sh から、AI入力の出力と同時に実行する。
--
-- 固定する表
--   test_spec_validation_inputs     … 入力（inputKey）単位。ex_mirror_candidate から1回だけ投入する。
--                                     TARGET の判定（v_case_target）に使う
--   test_spec_validation_candidates … 対象（targetId）単位。上の表から集約して作る
--                                     （候補の計算を再実行しない）
--
-- 検証（ng_x / ng_y / ng_z / ng_y_coverage / ng_z_kind / ng_quota）と、
-- データ指示の TARGET の判定は、v_axis_* を再計算せず、これらの表を参照する。
-- これにより、AIが見た候補と検証が使う候補が必ず一致する。
--
-- axis ごとに縦持ちで保持する。
--   axis='X' … x_leaf_id・conv_model・input_count（同じ convModel の入力数）・
--              origin（X経路/Z経路）を併せて持つ
--   axis='Z' … z_kind を併せて持つ（判断型Zの検証に使う）
-- ============================================================

DELETE FROM test_spec_validation_inputs;
DELETE FROM test_spec_validation_candidates;

-- 入力単位の候補
INSERT INTO test_spec_validation_inputs (inputKey, targetId, convModel, axis, mirrorId, x_leaf_id, z_kind, origin, y_basis, y_min, y_max, exportedAt)
SELECT
    inputKey,
    targetId,
    convModel,
    axis,
    mirrorId,
    COALESCE(x_leaf_id, '-'),
    COALESCE(z_kind, '-'),
    COALESCE(origin, '-'),
    COALESCE(y_basis, '-'),
    y_min,
    y_max,
    datetime('now', 'localtime')
FROM ex_mirror_candidate
;

-- X軸の候補
--   PK が (targetId, axis, mirrorId) のため、同じ x_id が複数の入力から
--   出る場合は1行に集約する。origin は Z経路を優先する（MAX: 'Z経路' > 'X経路'）。
WITH g AS (
    SELECT
        targetId,
        mirrorId AS x_id,
        MIN(x_leaf_id)  AS x_leaf_id,
        MIN(convModel)  AS convModel,
        MAX(origin)     AS origin
    FROM test_spec_validation_inputs
    WHERE axis = 'X'
    GROUP BY targetId, mirrorId
),
n AS (
    SELECT
        targetId,
        convModel,
        COUNT(DISTINCT inputKey) AS inputCount
    FROM test_spec_validation_inputs
    WHERE axis = 'X'
    GROUP BY targetId, convModel
)
INSERT INTO test_spec_validation_candidates (targetId, axis, mirrorId, x_leaf_id, z_kind, conv_model, input_count, origin, exportedAt)
SELECT
    g.targetId,
    'X',
    g.x_id,
    g.x_leaf_id,
    '-',
    g.convModel,
    COALESCE(n.inputCount, 0),
    g.origin,
    datetime('now', 'localtime')
FROM g
LEFT JOIN n
    ON n.targetId = g.targetId
   AND n.convModel = g.convModel
;

-- Y軸の候補
INSERT INTO test_spec_validation_candidates (targetId, axis, mirrorId, x_leaf_id, z_kind, conv_model, input_count, origin, exportedAt)
SELECT DISTINCT
    c.targetId,
    'Y',
    c.mirrorId,
    '-',
    '-',
    '-',
    0,
    '-',
    datetime('now', 'localtime')
FROM test_spec_validation_inputs c
WHERE c.axis = 'Y'
;

-- Z軸の候補
INSERT INTO test_spec_validation_candidates (targetId, axis, mirrorId, x_leaf_id, z_kind, conv_model, input_count, origin, exportedAt)
SELECT
    c.targetId,
    'Z',
    c.mirrorId,
    '-',
    MIN(c.z_kind),
    '-',
    0,
    '-',
    datetime('now', 'localtime')
FROM test_spec_validation_inputs c
WHERE c.axis = 'Z'
GROUP BY c.targetId, c.mirrorId
;
