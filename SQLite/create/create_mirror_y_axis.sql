-- ============================================================
-- no.13 create_mirror_y_axis
--
-- 鏡の原理 Y軸カタログ（V2）。
--
-- V2での変更点
--   ・root_id を追加（value / digit / array / filename / filevolume の分離）
--   ・domains_name を y_name へ改名
--
-- root_id により、convModel と組み合わせて適用するYルートを選び分ける。
--   value_length   … 値の範囲、文字数
--   digit_length   … 桁数
--   array_length   … 要素数
--   filename_length / filevolume_size … ファイル関連
--
-- y_id は既存の test_spec や生成器との互換のため、
-- length_* 等の名称をそのまま維持している。
-- ============================================================

CREATE TABLE IF NOT EXISTS mirror_y_axis (
    n        INTEGER PRIMARY KEY,
    root_id  TEXT,   -- Yルート（適用の単位）
    y_id     TEXT,   -- 観点のID
    y_name   TEXT,   -- 観点の名称（旧 domains_name）
    logic    TEXT    -- 判定ロジック（len == min 等）
);
