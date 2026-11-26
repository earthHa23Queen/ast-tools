-- ============================================================
-- no.53 x（L1 全件取得）
--
-- mirror_x_axis（X軸カタログ V2）の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- 階層
--   root_id      : 型別ルート（string / numeric / datetime / filedata）
--   branch_id    : 物理表現（半角 / 全角 など）
--   leaf_id      : ドメイン（絞り込みの単位）
--   leaf_edge_id : ドメインの要素（記号1文字など）
-- ============================================================

CREATE VIEW IF NOT EXISTS x AS
SELECT
    n,
    root_id,
    branch_id,
    leaf_id,
    leaf_edge_id,
    x_id,
    x_name
FROM mirror_x_axis
;
