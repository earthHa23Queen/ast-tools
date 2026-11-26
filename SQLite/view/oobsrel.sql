-- ============================================================
-- no.193 oobsrel（L1 全件取得）
--
-- oracle_observation_relation（観測対象 × 関係の、許される組み合わせのマスタ）の
-- 全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
-- ============================================================

CREATE VIEW IF NOT EXISTS oobsrel AS
SELECT
    n,
    observation_id,
    relation_id,
    memo
FROM oracle_observation_relation
;
