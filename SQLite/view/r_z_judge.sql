-- ============================================================
-- no.87 r_z_judge（L2 特殊行の抽出）
--
-- 判断型のZ軸観点を抽出する。
--
-- 判断型とは、正常領域が閉じておらず、何を試すかの取捨選択に
-- 知見が要るもの。SQL / HTML / OS Command Injection、
-- email・電話番号・郵便番号などの業務固有形式が該当する。
--
-- これらを決定論で扱おうとすると、攻撃パターンの陳腐化に
-- 追随できない（いたちごっこになる）。
-- そのため、適用の可否はAIが判断し、選ばれたものだけを
-- 仕様に残す。要素の供給は z_x_element から行う。
--
-- 品質観点優先順位表の運用
--   Injection系は「特定解釈経路への到達に合理的根拠がある場合」に
--   限定される。X 経路の範囲（x_axis_rank）には載せず、
--   Z 経路（z_x_element）だけで供給する。
--
-- z_id = 'Nothing' の行は見出し行のため除外する。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_z_judge AS
SELECT
    n,
    category_id,
    group_id,
    z_type,
    z_name,
    z_id,
    z_kind,
    variants
FROM z
WHERE z_id <> 'Nothing'
  AND z_kind = '判断型'
;
