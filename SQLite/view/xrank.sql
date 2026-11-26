-- ============================================================
-- no.57 xrank（L1 全件取得）
--
-- x_axis_rank の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- X軸の採用候補（要素単位）。
--   採用の単位 : x_id（mirror_x_axis の要素）
--   並び       : 同じ quality_id の中で rank の小さい順
--
-- 品質レベルごとの採用本数は quota（quality_level_quota）が決める。
-- ============================================================

CREATE VIEW IF NOT EXISTS xrank AS
SELECT
    n,
    conv_model,
    root_id,
    branch_id,
    leaf_id,
    leaf_edge_id,
    x_id,
    quality_id,
    rank,
    memo
FROM x_axis_rank
;
