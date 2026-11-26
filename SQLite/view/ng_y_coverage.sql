-- ============================================================
-- no.136 ng_y_coverage（L5 検証）
--
-- Y軸の網羅漏れを検出する。
-- Y 候補があるテスト対象では、その Y の観点をすべてテスト仕様書に
-- 含めることを必須とする（プロンプト §18 の必須網羅条件）。
--
-- 照合
--   snapc（エクスポート時点の候補）の axis = 'Y' の観点のうち、
--   同じ targetId の spec に、その観点ID_Y のケースが1件も無いもの。
--
-- 出力は「テスト対象 × 使われなかった y_id」。ケース単位ではなく対象単位。
--
-- 注意
--   候補のスナップショットは (targetId, y_id) の単位で、入力（引数）を
--   区別しない。同じ y_id が複数の引数に対する候補でも、
--   対象内で1件でもケースがあれば満たされたとみなす。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_y_coverage AS
SELECT
    c.targetId,
    c.mirrorId AS y_id
FROM snapc c
LEFT JOIN spec_data s
    ON s.targetId = c.targetId
   AND s.観点ID_Y = c.mirrorId
WHERE c.axis = 'Y'
  AND s.targetId IS NULL
;
