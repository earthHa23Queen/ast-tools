-- ============================================================
-- no.128 ng_required（L5 検証）
--
-- テスト仕様書（spec）の必須列の欠落を検出する。
-- 出力は「ケース × 欠落した列」。1ケースで複数列が欠ければ複数行になる。
--
-- 欠落の定義
--   NULL、または空白のみ。
--   '-'（該当なしの表記）は、欠落とは扱わない。
--
-- 必須列
--   CaseNo / targetId / 大分類 / 中分類 / 小分類 /
--   観点ID_X / 観点ID_Y / 観点ID_Z / ケース内容 / 操作手順 / 確認内容 /
--   確認手順 / 想定結果 / 想定結果判断基準・判断手順 /
--   generatorTarget / generatorRule
--
-- 実装上の注意
--   spec_data は1回だけ参照し、列名の一覧（c）との結合で16列を順に調べる。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_required AS
SELECT
    COALESCE(s.CaseNo, '(CaseNoなし)') AS caseNo,
    c.col AS missingColumn
FROM spec_data s
JOIN (
    SELECT 'CaseNo' AS col
    UNION ALL SELECT 'targetId'
    UNION ALL SELECT '大分類'
    UNION ALL SELECT '中分類'
    UNION ALL SELECT '小分類'
    UNION ALL SELECT '観点ID_X'
    UNION ALL SELECT '観点ID_Y'
    UNION ALL SELECT '観点ID_Z'
    UNION ALL SELECT 'ケース内容'
    UNION ALL SELECT '操作手順'
    UNION ALL SELECT '確認内容'
    UNION ALL SELECT '確認手順'
    UNION ALL SELECT '想定結果'
    UNION ALL SELECT '想定結果判断基準・判断手順'
    UNION ALL SELECT 'generatorTarget'
    UNION ALL SELECT 'generatorRule'
) c
WHERE TRIM(
    CASE c.col
        WHEN 'CaseNo'          THEN s.CaseNo
        WHEN 'targetId'        THEN s.targetId
        WHEN '大分類'           THEN s.大分類
        WHEN '中分類'           THEN s.中分類
        WHEN '小分類'           THEN s.小分類
        WHEN '観点ID_X'         THEN s.観点ID_X
        WHEN '観点ID_Y'         THEN s.観点ID_Y
        WHEN '観点ID_Z'         THEN s.観点ID_Z
        WHEN 'ケース内容'        THEN s.ケース内容
        WHEN '操作手順'          THEN s.操作手順
        WHEN '確認内容'          THEN s.確認内容
        WHEN '確認手順'          THEN s.確認手順
        WHEN '想定結果'          THEN s.想定結果
        WHEN '想定結果判断基準・判断手順' THEN s."想定結果判断基準・判断手順"
        WHEN 'generatorTarget' THEN s.generatorTarget
        WHEN 'generatorRule'   THEN s.generatorRule
    END
) IS NULL
   OR TRIM(
    CASE c.col
        WHEN 'CaseNo'          THEN s.CaseNo
        WHEN 'targetId'        THEN s.targetId
        WHEN '大分類'           THEN s.大分類
        WHEN '中分類'           THEN s.中分類
        WHEN '小分類'           THEN s.小分類
        WHEN '観点ID_X'         THEN s.観点ID_X
        WHEN '観点ID_Y'         THEN s.観点ID_Y
        WHEN '観点ID_Z'         THEN s.観点ID_Z
        WHEN 'ケース内容'        THEN s.ケース内容
        WHEN '操作手順'          THEN s.操作手順
        WHEN '確認内容'          THEN s.確認内容
        WHEN '確認手順'          THEN s.確認手順
        WHEN '想定結果'          THEN s.想定結果
        WHEN '想定結果判断基準・判断手順' THEN s."想定結果判断基準・判断手順"
        WHEN 'generatorTarget' THEN s.generatorTarget
        WHEN 'generatorRule'   THEN s.generatorRule
    END
) = ''
;
