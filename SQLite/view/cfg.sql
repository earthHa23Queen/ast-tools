-- ============================================================
-- no.60 cfg（L1 全件取得）
--
-- ast_db_config の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- scope の解決（言語別 > global）は v_config が行う。
-- 用途別のビューは cfg ではなく v_config を参照すること。
-- ============================================================

CREATE VIEW IF NOT EXISTS cfg AS
SELECT
    config_key,
    scope,
    config_value,
    value_type,
    memo
FROM ast_db_config
;
