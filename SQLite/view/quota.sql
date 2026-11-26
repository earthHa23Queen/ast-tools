-- ============================================================
-- no.58 quota（L1 全件取得）
--
-- quality_level_quota の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- 品質レベル × conv_model × quality_id ごとの、X の採用本数。
--   quota = -1 … その観点の要素をすべて採用
-- ============================================================

CREATE VIEW IF NOT EXISTS quota AS
SELECT
    n,
    quality_level,
    conv_model,
    quality_id,
    quota,
    memo
FROM quality_level_quota
;
