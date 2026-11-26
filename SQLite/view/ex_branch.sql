-- ============================================================
-- no.124 ex_branch（L6 エクスポート）
--
-- 分岐（制御構造）の件数を、テスト対象×種類ごとに出す。
-- テスト対象（isTarget = 1）のみ。
--
-- 未決事項1：この結果を AI へ渡すかどうかは、まだ決まっていない。
--   渡すと網羅の目安になるが、実装から期待値を作る方向へ
--   誘導する恐れがある。
--   このビューは用意するが、ex_ai_input には結合しない。
--   渡す場合は、エクスポートのシェルで別ファイルとして出す。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_branch AS
SELECT
    b.targetId,
    b.controlKind,
    b.controlCount,
    b.itemCount
FROM v_branch b
JOIN v_target t
    ON t.targetId = b.targetId
   AND t.isTarget = 1
;
