-- ============================================================
-- no.70 r_catch（L2 特殊行の抽出）
--
-- catch が捕捉する例外型を1件1行で抽出する（ITEM × catchType）。
--
-- マルチキャッチ（catch (IOException | SQLException e)）は
-- Cleaner が構文解析で分割しているため、型ごとに1行となる。
-- 型が1つの場合も、同じ形で1行が出力される。
--
-- 座標は元の構造行と同じ。
-- そのため r_struct と process1〜9 で結合できる。
--
-- 注意
--   ここで得られるのは「メソッド内部で捕捉している例外」であり、
--   メソッドが送出する例外（throws節）ではない。
--   throws節はASTツールの取得対象外としている。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_catch AS
SELECT
    filePath,
    className,
    methodName,
    process1,
    process2,
    process3,
    process4,
    process5,
    process6,
    process7,
    process8,
    process9,
    itemIndex,
    itemText
FROM mlc
WHERE rowType = 'ITEM'
  AND itemKind = 'catchType'
;
