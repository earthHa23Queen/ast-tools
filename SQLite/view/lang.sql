-- ============================================================
-- no.56 lang（L1 全件取得）
--
-- lang_data_models の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- 型の文字列（int / String / List など）から conv_model への対応を持つ。
-- 対象言語での絞り込みは、参照側（v_conv など）が
-- v_config の target_language と突き合わせて行う。
--
-- min_value / max_value は、言語の物理制約ではなく
-- 慣例的な基準値が入っている（String の 1〜255 など）。
-- この位置づけの見直しは別議論として据え置いている。
-- ============================================================

CREATE VIEW IF NOT EXISTS lang AS
SELECT
    n,
    language,
    data_model,
    memo,
    conv_model,
    min_value,
    max_value
FROM lang_data_models
;
