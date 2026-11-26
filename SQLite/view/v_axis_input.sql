-- ============================================================
-- no.117 v_axis_input（L4b 軸の適用）
--
-- 入力値ごとに、X / Y / Z の候補を「軸ごとに」縦持ちで出す。
-- X × Y × Z の直積は作らない。どの組み合わせを使うか（意味のある組か）は
-- AI が候補の中から選ぶ。決定論が担うのは、候補の確定と網羅の検証である。
--
-- 行の単位
--   (inputKey, axis, mirrorId) の1行。
--   1入力あたりの行数は X + Y + Z の和になる（直積の積ではない）。
--
-- 加工の内容
--   u_axis_input を1回だけ参照し、(inputKey, axis, mirrorId) で集約する。
--   同じ x_id が X経路と Z経路の両方から供給される場合は、Z経路として1行にする
--   （Z経路のほうが「なぜその要素を使うのか」という意味を持つため）。
--
-- axis = 'X'
--   mirrorId … x_id
--   origin   … X経路（品質レベルで採用された要素）/ Z経路（Z が要求する要素）
--   pair     … Z経路のとき、その x_id を要求する z_id（複数なら ',' 区切り）。無ければ '-'
--
-- axis = 'Y'
--   mirrorId … y_id
--   y_basis  … 確定（アノテーション由来）/ 既定値（lang_data_models 等）/ 未解決（AI が判断）
--   y_min / y_max … 根拠が 既定値 のときの既定の境界値（それ以外は NULL）
--   適用できる Y が無い入力は、Y の行を持たない。
--
-- axis = 'Z'
--   mirrorId … z_id
--   z_kind   … 確定型 / 確定型文脈 / 判断型
--   z_group_id … Z の group_id。injection（SQL・OS コマンド・HTML/Script・数式）は
--                Y を組み合わせない（y_id = '-'）。email・電話番号・郵便番号などは組み合わせる
--   pair     … その z_id が要求する x_id（シード。複数なら ',' 区切り）。無ければ '-'
-- ============================================================

CREATE VIEW IF NOT EXISTS v_axis_input AS
SELECT
    inputKey,
    targetId,
    convModel,
    axis,
    mirrorId,
    MIN(name) AS name,
    MIN(x_leaf_id) AS x_leaf_id,
    MIN(z_kind) AS z_kind,
    MIN(z_group_id) AS z_group_id,
    MAX(origin) AS origin,
    COALESCE(GROUP_CONCAT(DISTINCT NULLIF(pair, '-')), '-') AS pair,
    MIN(y_basis) AS y_basis,
    MIN(y_min) AS y_min,
    MIN(y_max) AS y_max
FROM u_axis_input
GROUP BY inputKey, targetId, convModel, axis, mirrorId
;
