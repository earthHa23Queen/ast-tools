-- ============================================================
-- no.74 r_enum（L2 特殊行の抽出）
--
-- 列挙子1件につき1行。SLOT × enum の行を抽出する。
--
-- slotIndex が宣言順（ordinal に相当）。
-- ASTでは20件ごとにページ分割されているが、
-- Cleaner が process3 × 20 + 列番号で通し番号へ戻している。
--
-- 用途
--   enum型の引数に対する「定義内の値」の供給元となる。
--   Z軸のコード値妥当性（定義内 / 定義外）の判断にも使う。
--
-- 注意
--   列挙子のコンストラクタ引数（Status("01") の "01" など）は
--   ASTツールの取得対象外としているため、ここには含まれない。
--   取得できるのは列挙子の名前のみ。
--
-- 列挙子が0件のenumでも、ASTは全列ハイフンの行を1行出力する。
-- その行は slotRaw が存在しないため、この抽出には現れない。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_enum AS
SELECT
    filePath,
    className,
    slotIndex AS enumIndex,
    enumConstName
FROM mlc
WHERE rowType = 'SLOT'
  AND rowKind = 'enum'
;
