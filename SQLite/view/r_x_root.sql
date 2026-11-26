-- ============================================================
-- no.82 r_x_root（L2 特殊行の抽出）
--
-- X軸カタログのうち、型別ルートの行のみを抽出する。
--
-- V2で新設したルート
--   string_root   … 文字列として解釈できる値
--   numeric_root  … 数値型そのもの
--   datetime_root … 日時型そのもの
--   filedata_root … ファイルデータ
--
-- ルートの行は、自身が root_id と同じ x_id を持ち、
-- branch_id 以下が 'Nothing' となる行。
--
-- 用途
--   convModel から、適用するルートを決める際の一覧として使う。
--   （実際の絞り込みは v_axis_x が行う）
-- ============================================================

CREATE VIEW IF NOT EXISTS r_x_root AS
SELECT
    n,
    root_id,
    x_id,
    x_name
FROM x
WHERE branch_id = 'Nothing'
  AND leaf_id = 'Nothing'
  AND leaf_edge_id = 'Nothing'
;
