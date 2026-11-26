-- ============================================================
-- no.69 r_case（L2 特殊行の抽出）
--
-- case のラベルを1件1行で抽出する（ITEM × caseLabel）。
--
-- ASTの processContent は 'case A, B:' のように
-- 複数のラベルを1つの値に持つため、Cleaner が分割している。
-- ラベルが1つの場合も、同じ形で1行が出力される。
--
-- 座標は元の構造行と同じ。
-- そのため r_struct と process1〜9 で結合できる。
--
-- itemText には、定数名・リテラル・パターン（case String s）が入り得る。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_case AS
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
  AND itemKind = 'caseLabel'
;
