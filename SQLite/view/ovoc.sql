-- ============================================================
-- no.192 ovoc（L1 全件取得）
--
-- oracle_vocabulary（オラクルの語彙のマスタ）の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
-- ============================================================

CREATE VIEW IF NOT EXISTS ovoc AS
SELECT
    n,
    vocab_type,
    vocab_id,
    vocab_name,
    group_id,
    opposite_id,
    needs_second_run,
    needs_partner,
    requires_basis,
    ref_format,
    unit_test_use,
    memo
FROM oracle_vocabulary
;
