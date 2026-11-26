-- ============================================================
-- no.19 create_x_axis_rank
--
-- X軸の採用候補（要素単位）と、その品質観点・序列。
--
-- 型（conv_model）ごとに、どの X の要素（x_id）を範囲に載せるかを持つ。
-- 品質レベルごとの採用本数は quality_level_quota が決める。
--   採用の対象  … このテーブルに載っている要素のみ
--   採用の順序  … 同じ quality_id の中で rank の小さい順に、quota の本数まで
--
-- 言語は持たない。言語差は lang_data_models が conv_model に吸収している。
-- 要素の帰属（root_id〜leaf_edge_id）は、人が見やすいように持つ。
-- ビューは x_id で mirror_x_axis と結合し、木の情報は mirror_x_axis を正とする。
--
-- 用途を固定するための x_id（hw_delimiter_* / hw_escape_*）は、
-- このテーブルには載せず、z_x_element（Z経路）だけで供給する。
-- ============================================================

CREATE TABLE IF NOT EXISTS x_axis_rank (
    n              INTEGER PRIMARY KEY,
    conv_model     TEXT,     -- STRING / CHAR / NUMBER / DECIMAL / DATE / DATETIME / FILE
    root_id        TEXT,     -- mirror_x_axis.root_id
    branch_id      TEXT,     -- mirror_x_axis.branch_id
    leaf_id        TEXT,     -- mirror_x_axis.leaf_id（datetime は Nothing）
    leaf_edge_id   TEXT,     -- mirror_x_axis.leaf_edge_id
    x_id           TEXT,     -- mirror_x_axis.x_id（採用の単位となる要素）
    quality_id     INTEGER,  -- 品質観点優先順位表の分類（1〜15）
    rank           INTEGER,  -- 同じ quality_id の中での序列
    memo           TEXT
);
