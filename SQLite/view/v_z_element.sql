-- ============================================================
-- no.115 v_z_element（L4b 軸の適用）
--
-- Z 軸の観点が要求する X 軸の要素を供給する（Z経路）。
--
-- 結合は z_x_element と x_id のみで行う。
--   v_axis_z（適用される Z） × zx（z_id → x_id の対応、1対多）
--   × x（x_id の実体）
--
-- これにより、X 軸の要素の採用（品質レベルの本数枠）とは独立に、
-- Z が確認するために必要な要素が決定論で供給される。
--
-- 対象
--   z_kind = 確定型 / 確定型文脈 / 判断型 のすべて。
--   ・確定型      … 適用も要素も決定論。
--   ・確定型文脈  … 適用可否のみ AI が判断する。
--   ・判断型      … 適用も要素の選択も AI が行う。z_x_element の行は
--                   「AI が選ぶための種」であり、AI は種の中から観点ID_X を選ぶ。
--                   具体値は AI が作らず、後段の Data Generator が作る。
--   z_kind は候補に付いて AI へ渡り、ng_z_kind が判断型の根拠を検証する。
--
-- 供給する x_id
--   要素（グループの子、グループ、leaf）に加えて、leaf を持たない木（日時）の
--   branch も要素として供給する。root と、配下に leaf を持つ branch は
--   まとまりを表す行のため供給しない。
--   x_id が X カタログに存在しない行は、供給しない。
--
-- z_group_id
--   Z の group_id。u_axis_input が X の候補（origin = Z経路）に引き継ぐ
--   （injection は Y を組み合わせない）。
--
-- x_leaf_id
--   要素が属する leaf。leaf を持たない木（日時）は branch。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_z_element AS
SELECT
    a.inputKey,
    a.inputKind,
    a.targetId,
    a.convModel,
    a.z_id,
    a.z_kind,
    a.group_id AS z_group_id,
    CASE WHEN x.leaf_id <> 'Nothing' THEN x.leaf_id ELSE x.branch_id END AS x_leaf_id,
    CASE WHEN x.leaf_edge_id <> 'Nothing' THEN x.leaf_edge_id ELSE '-' END AS x_leaf_edge_id,
    x.x_id,
    x.x_name
FROM v_axis_z a
JOIN zx
    ON zx.z_id = a.z_id
JOIN x
    ON x.x_id = zx.x_id
WHERE x.branch_id <> 'Nothing'
  AND (
        x.leaf_id <> 'Nothing'
        OR NOT EXISTS (
            SELECT 1
            FROM x c
            WHERE c.root_id = x.root_id
              AND c.branch_id = x.branch_id
              AND c.leaf_id <> 'Nothing'
        )
  )
;
