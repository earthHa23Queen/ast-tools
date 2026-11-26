-- ============================================================
-- no.129 ng_row（L5 検証）
--
-- テスト仕様書（spec_data）の行の形式不正を検出する。
-- 出力は「ケース × 不正の理由」。
--
-- 検出する理由
--   観点IDに前後の空白
--     観点ID_X / Y / Z の前後に空白がある。
--   観点IDに区切り文字
--     観点ID_X / Y / Z に空白・カンマ・縦線（|）が含まれる。
--     generatorRule（X=..|Y=..|Z=..）を壊すため。
--
-- CaseNo の形式は検査しない。
-- CaseNo はテスト仕様書の取込時に SQL が採番する（Docs/10_DataMaster/case_no_rule.md）ため、
-- 形式は必ず正しい（V5 で「CaseNo形式不正」の検査を外した）。
--
-- 存在しない対象・候補外の観点IDなど、内容の不整合は
-- ng_target / ng_x / ng_y / ng_z が検出する。
-- ここでは値の中身を照合せず、形だけを見る。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_row AS
SELECT
    s.CaseNo AS caseNo,
    '観点IDに前後の空白' AS reason
FROM spec_data s
WHERE s.観点ID_X <> TRIM(s.観点ID_X)
   OR s.観点ID_Y <> TRIM(s.観点ID_Y)
   OR s.観点ID_Z <> TRIM(s.観点ID_Z)

UNION ALL

SELECT
    s.CaseNo,
    '観点IDに区切り文字'
FROM spec_data s
WHERE INSTR(TRIM(s.観点ID_X), ' ') > 0 OR INSTR(s.観点ID_X, ',') > 0 OR INSTR(s.観点ID_X, '|') > 0
   OR INSTR(TRIM(s.観点ID_Y), ' ') > 0 OR INSTR(s.観点ID_Y, ',') > 0 OR INSTR(s.観点ID_Y, '|') > 0
   OR INSTR(TRIM(s.観点ID_Z), ' ') > 0 OR INSTR(s.観点ID_Z, ',') > 0 OR INSTR(s.観点ID_Z, '|') > 0
;
