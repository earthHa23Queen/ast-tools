-- ============================================================
-- no.194 ostub（L1 全件取得）
--
-- oracle_stub_pattern（スタブの生成パターンのマスタ）の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- コード生成の工程で使う。仕様書生成の工程では、どのビューも参照しない。
-- ============================================================

CREATE VIEW IF NOT EXISTS ostub AS
SELECT
    n,
    dimension_id,
    pattern_id,
    pattern_name,
    memo
FROM oracle_stub_pattern
;
