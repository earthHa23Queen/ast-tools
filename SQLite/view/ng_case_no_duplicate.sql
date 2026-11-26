-- ============================================================
-- no.135 ng_case_no_duplicate（L5 検証）
--
-- テスト仕様書（spec）の CaseNo の重複を検出する（規則 §11）。
--
-- 出力は「重複している CaseNo × 件数」。
--
-- 注意
--   test_spec は CaseNo に主キー制約を持つため、同じ CaseNo の行を
--   取り込もうとすると、取り込み自体が失敗する。
--   このビューが結果を返すのは、主キー制約を外した場合、または
--   CaseNo が NULL の行が複数ある場合（SQLite の主キーは NULL を許す）に限られる。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_case_no_duplicate AS
SELECT
    s.CaseNo AS caseNo,
    COUNT(*) AS duplicateCount
FROM spec s
GROUP BY s.CaseNo
HAVING COUNT(*) > 1
;
