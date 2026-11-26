-- ============================================================
-- no.63 snapt（L1 全件取得）
--
-- test_spec_validation_targets の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- エクスポート時点のテスト対象を固定したスナップショット。
-- ng_target が、この表に無い targetId を検出する。
-- ============================================================

CREATE VIEW IF NOT EXISTS snapt AS
SELECT
    targetId,
    exportedAt
FROM test_spec_validation_targets
;
