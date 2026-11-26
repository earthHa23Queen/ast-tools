-- ============================================================
-- no.108 v_branch（L4a 入力の確定）
--
-- テスト対象ごとの分岐（制御構造）の件数を、種類別にまとめる。
-- 網羅の目安として使う。
--
-- 出力は「テスト対象1件 × 制御構造の種類1件」。
--   controlKind … if / else if / else / for / foreach / while / do /
--                 case / default / try / catch / finally
--   controlCount … その種類の構造の数
--   itemCount    … 中身の数
--                   case … case ラベルの数（複数ラベルは展開済み）
--                   catch … catch する型の数（マルチキャッチは展開済み）
--                   それ以外は controlCount と同じ
--
-- 引数行・enum行・定数行などの特殊行（process2 <= 0）は
-- r_struct が除外しているため、ここには現れない。
--
-- 注意
--   この結果を AI へ渡すかどうかは未決事項1として据え置いている。
--   ここでは集計までを行い、渡す・渡さないは ex_branch の扱いで決める。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_branch AS
SELECT
    s.filePath || '#' || s.className || '#' || s.process1 AS targetId,
    s.filePath,
    s.className,
    s.methodName,
    s.process1,
    s.controlKind,
    COUNT(*) AS controlCount,

    CASE s.controlKind
        WHEN 'case' THEN (
            SELECT COUNT(*)
            FROM r_case c
            WHERE c.filePath = s.filePath
              AND c.className = s.className
              AND c.process1 = s.process1
        )
        WHEN 'catch' THEN (
            SELECT COUNT(*)
            FROM r_catch k
            WHERE k.filePath = s.filePath
              AND k.className = s.className
              AND k.process1 = s.process1
        )
        ELSE COUNT(*)
    END AS itemCount
FROM r_struct s
GROUP BY
    s.filePath,
    s.className,
    s.methodName,
    s.process1,
    s.controlKind
;
