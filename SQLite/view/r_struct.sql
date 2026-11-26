-- ============================================================
-- no.68 r_struct（L2 特殊行の抽出）
--
-- 制御構造の処理単位。BASE × structure の行を抽出する。
--
-- 座標（process1〜9）は桁上げ式。
--   深さ     : 0でない最後の桁の位置
--   親       : その桁を0にした座標
--   兄弟の順 : その深さの桁の値
-- これらの導出は参照側（v_branch など）で行う。
--
-- controlKind は Cleaner がトリミング済みの種類。
--   if / else if / else / for / foreach / while / do /
--   case / default / try / catch / finally
--
-- 注意
--   if チェーン、try 群、switch の case 群は、同じ深さの兄弟として
--   平らに並ぶ。まとまりの切れ目は、新しい if / try が現れることで
--   判別する（switch 自体の行は存在しない）。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_struct AS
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
    processContent,
    controlKind,
    controlText,
    controlText2,
    controlText3,
    catchTypeCount
FROM mlc
WHERE rowType = 'BASE'
  AND rowKind = 'structure'
;
