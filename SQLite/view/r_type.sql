-- ============================================================
-- no.73 r_type（L2 特殊行の抽出）
--
-- 型情報1件につき1行。SLOT × type の行を抽出する。
--
-- refKind の種類
--   package    … パッケージ名。宣言が無い場合は refName が '-'
--   outer      … 直近の外側の型（ネストした型・ローカルの型のみ）
--   extends    … 上位のクラス、または上位の interface
--   implements … 実装した interface
--   kind       … 型の種別（CLASS / INTERFACE / ENUM / RECORD）
--   typeparam  … 型自身の型パラメータ（上限の記述を含む）
--   methodtypeparam … メソッド・コンストラクタの型パラメータ（先頭の数値はそのメソッドの process1）
--
-- 1つの型につき package は必ず1行あり、extends / implements は
-- 記述されている数だけ行が並ぶ。
--
-- これらは type_level_cleaner（tlc）にも整形済みで入っているが、
-- こちらは元の記述そのままの形。完全修飾名の解決結果が必要な場合は
-- tlc 側（refFqn）を使う。
--
-- 定数行と同じく、process1 と methodName は借りたものであり、
-- メソッドのキーとしては使わない。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_type AS
SELECT
    filePath,
    className,
    slotIndex AS refIndex,
    slotRaw,
    refKind,
    refName
FROM mlc
WHERE rowType = 'SLOT'
  AND rowKind = 'type'
;
