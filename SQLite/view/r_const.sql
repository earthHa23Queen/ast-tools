-- ============================================================
-- no.72 r_const（L2 特殊行の抽出）
--
-- 定数1件につき1行。SLOT × const の行を抽出する。
--
-- ASTツールは、検証アノテーションの値に名前が現れた
-- static final の整数定数だけを出力している。
-- そのため、ここにある定数は「境界値の解決に使われ得るもの」に限られる。
--
-- 定数は型に属する事実であり、ASTでは process1 と methodName を
-- 借りて出力されている。この2列はメソッドのキーとしては使わないこと。
-- 定数の所属は filePath + className で判断する。
--
-- constValue は Cleaner が数値化した値。
-- constValueState が '確定' のときのみ有効で、
-- '未解決' の場合は -1 が入っている。
--
-- 参考
--   定数参照の名前解決（自身の型 → 上位の型 → 外側の型 → static import）は
--   Cleaner 側で完了しており、その結果は field_level_cleaner の
--   境界値スロットに反映済みである。
--   このビューは、解決の根拠を確認するために使う。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_const AS
SELECT
    filePath,
    className,
    slotIndex AS constIndex,
    slotRaw,
    constName,
    constValue,
    constValueState
FROM mlc
WHERE rowType = 'SLOT'
  AND rowKind = 'const'
;
