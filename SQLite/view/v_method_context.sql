-- ============================================================
-- no.107 v_method_context（L4a 入力の確定）
--
-- テスト対象の文脈情報（role と import）をまとめる。
-- AI が対象の意味を読み取るための材料であり、判定には使わない。
--
-- role
--   ASTツールが抽出したメソッドの役割説明（Javadoc 由来）。
--   無ければ '記載なし'。
--
-- imports
--   対象が属するファイルの import 宣言（importName）を ' / ' で連結した文字列。
--   ファイル単位の情報であり、同じファイルのメソッドは同じ値になる。
--   import が無いファイルは '-'。
--
-- 対象の絞り込みは行わない（全メソッドを返す）。
-- 抽象・暗黙などの除外は v_target が行い、ex_target で結合される。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_method_context AS
SELECT
    m.filePath || '#' || m.className || '#' || m.process1 AS targetId,
    m.filePath,
    m.className,
    m.methodName,
    m.process1,
    m.role,

    (
        SELECT COUNT(*)
        FROM r_import i
        WHERE i.filePath = m.filePath
    ) AS importCount,

    COALESCE(
        (
            SELECT GROUP_CONCAT(x.importName, ' / ')
            FROM (
                SELECT i.importName
                FROM r_import i
                WHERE i.filePath = m.filePath
                ORDER BY i.importIndex
            ) x
        ),
        '-'
    ) AS imports
FROM r_method m
;
