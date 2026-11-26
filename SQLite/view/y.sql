-- ============================================================
-- no.54 y（L1 全件取得）
--
-- mirror_y_axis（Y軸カタログ V2）の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- root_id が適用の単位。
--   value_length    : 値の範囲・文字数
--   digit_length    : 桁数
--   array_length    : 要素数
--   filename_length / filevolume_size : ファイル関連
--
-- どのルートを適用するかは、convModel と境界値のスロットから
-- v_axis_y が決める。
-- ============================================================

CREATE VIEW IF NOT EXISTS y AS
SELECT
    n,
    root_id,
    y_id,
    y_name,
    logic
FROM mirror_y_axis
;
