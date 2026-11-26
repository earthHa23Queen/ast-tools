-- ============================================================
-- no.116 u_axis_input（L4b 軸の適用。L3 のユニオン）
--
-- 入力値ごとの X / Y / Z の候補の元を、UNION ALL で1つにまとめる。
-- 加工・絞り込みは行わない（同じ x_id の重複の整理は v_axis_input が行う）。
--
-- 供給元（それぞれ1回だけ参照する）
--   v_axis_x     … axis = 'X'。origin = X経路（品質レベルで採用された要素）
--   v_z_element  … axis = 'X'。origin = Z経路（Z が要求する要素。pair = 要求する z_id）
--   v_axis_y     … axis = 'Y'。根拠（y_basis）と既定の境界値（y_min / y_max）
--   v_axis_z     … axis = 'Z'。pair = その Z が要求する x_id（seedX）
--
-- 列の意味
--   mirrorId  … x_id / y_id / z_id（axis による）
--   pair      … X経路 = '-'、Z経路 = 要求する z_id、Z = 要求する x_id（複数は ',' 区切り）
--   name      … axis = 'X' のとき x_name。それ以外は '-'
-- ============================================================

CREATE VIEW IF NOT EXISTS u_axis_input AS
SELECT
    inputKey,
    targetId,
    convModel,
    'X' AS axis,
    x_id AS mirrorId,
    x_name AS name,
    x_leaf_id,
    '-' AS z_kind,
    '-' AS z_group_id,
    'X経路' AS origin,
    '-' AS pair,
    '-' AS y_basis,
    NULL AS y_min,
    NULL AS y_max
FROM v_axis_x

UNION ALL

SELECT
    inputKey,
    targetId,
    convModel,
    'X',
    x_id,
    x_name,
    x_leaf_id,
    '-',
    '-',
    'Z経路',
    z_id,
    '-',
    NULL,
    NULL
FROM v_z_element

UNION ALL

SELECT
    inputKey,
    targetId,
    convModel,
    'Y',
    y_id,
    '-',
    '-',
    '-',
    '-',
    '-',
    '-',
    basis,
    defMin,
    defMax
FROM v_axis_y

UNION ALL

SELECT
    inputKey,
    targetId,
    convModel,
    'Z',
    z_id,
    '-',
    '-',
    z_kind,
    group_id,
    '-',
    seedX,
    '-',
    NULL,
    NULL
FROM v_axis_z
;
