-- ============================================================
-- no.85 r_y_root（L2 特殊行の抽出）
--
-- Y軸カタログを、適用の単位である root_id で扱えるようにする。
--
-- V2のルート
--   value_length    … 値の範囲・文字数
--   digit_length    … 桁数
--   array_length    … 要素数
--   filename_length … ファイル名の文字数
--   filevolume_size … ファイル容量
--
-- どのルートを適用するかは、convModel と境界値のスロットの
-- 組み合わせで決まる（v_axis_y が判断する）。
--   SIZE_*   × STRING / CHAR            → value_length（文字数）
--   SIZE_*   × COLLECTION / SET / MAP → array_length（要素数）
--   VALUE_*  × NUMBER / DECIMAL         → value_length（値の範囲）
--   DIGITS_* × NUMBER / DECIMAL         → digit_length
--
-- y_id は既存の test_spec や生成器との互換のため、
-- length_* 等の名称を維持している。root_id と混同しないこと。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_y_root AS
SELECT
    n,
    root_id,
    y_id,
    y_name,
    logic
FROM y
WHERE y_id <> 'Nothing'
;
