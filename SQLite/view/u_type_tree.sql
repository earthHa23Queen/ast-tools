-- ============================================================
-- no.109 u_type_tree（L3 ユニオン）
--
-- 型ツリー 深さ1〜8 を UNION ALL で1つにまとめる。
-- 加工・絞り込みは行わない。
--
-- 深さごとのビューは列が同一のため、SELECT * で結合できる。
-- （列を変更するときは v_type_tree_1〜8 をすべて同時に直すこと）
--
-- inputKey は根となる引数の inputKey。
-- 木の中の位置は path と depth で表す。
-- ============================================================

CREATE VIEW IF NOT EXISTS u_type_tree AS
SELECT * FROM v_type_tree_1
UNION ALL

SELECT * FROM v_type_tree_2
UNION ALL

SELECT * FROM v_type_tree_3
UNION ALL

SELECT * FROM v_type_tree_4
UNION ALL

SELECT * FROM v_type_tree_5
UNION ALL

SELECT * FROM v_type_tree_6
UNION ALL

SELECT * FROM v_type_tree_7
UNION ALL

SELECT * FROM v_type_tree_8
;
