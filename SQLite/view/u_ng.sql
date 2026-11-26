-- ============================================================
-- no.142 u_ng（L3 ユニオン）
--
-- 検証結果（ng_* の19本）を1つにまとめる。
-- ng_case_no_duplicate は外した（CaseNo はテスト仕様書の取込時に SQL が採番し、主キーで一意のため）。
-- 各ビューを UNION ALL するだけで、絞り込み・集計は行わない。
-- 列を揃えるために、各ビューの列を次の4列へ割り当てている。
--
--   ngName   … 検証の名前（ビュー名）
--   caseNo   … ケース単位の検証はその CaseNo。対象単位の検証は '-'
--   targetId … 対象単位の検証（ng_target / ng_y_coverage / ng_quota /
--              ng_case_duplicate）は targetId。それ以外は '-'
--   detail   … 何が問題か（欠落した列、候補に無い x_id など）
--
-- 件数を見るときは、ngName で GROUP BY する。
--   SELECT ngName, COUNT(*) FROM u_ng GROUP BY ngName;
--
-- 検証が1件も無ければ、このビューは0行になる。
-- ============================================================

CREATE VIEW IF NOT EXISTS u_ng AS
SELECT
    'ng_required' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    missingColumn AS detail
FROM ng_required

UNION ALL

SELECT
    'ng_row' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    reason AS detail
FROM ng_row

UNION ALL

SELECT
    'ng_target' AS ngName,
    caseNo AS caseNo,
    targetId AS targetId,
    targetId AS detail
FROM ng_target

UNION ALL

SELECT
    'ng_x' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    x_id AS detail
FROM ng_x

UNION ALL

SELECT
    'ng_y' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    y_id AS detail
FROM ng_y

UNION ALL

SELECT
    'ng_z' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    z_id AS detail
FROM ng_z

UNION ALL

SELECT
    'ng_case_duplicate' AS ngName,
    caseNo AS caseNo,
    targetId AS targetId,
    'X=' || x_id || '|Y=' || y_id || '|Z=' || z_id || ' 件数=' || duplicateCount AS detail
FROM ng_case_duplicate

UNION ALL

SELECT
    'ng_y_coverage' AS ngName,
    '-' AS caseNo,
    targetId AS targetId,
    y_id AS detail
FROM ng_y_coverage

UNION ALL

SELECT
    'ng_generator_rule' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    '期待=' || expectedRule || ' 実際=' || COALESCE(actualRule, '') AS detail
FROM ng_generator_rule

UNION ALL

SELECT
    'ng_generator_target' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    reason AS detail
FROM ng_generator_target

UNION ALL

SELECT
    'ng_z_kind' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    z_id AS detail
FROM ng_z_kind

UNION ALL

SELECT
    'ng_quota' AS ngName,
    '-' AS caseNo,
    targetId AS targetId,
    conv_model || ' 観点=' || quality_id || ' 使用=' || usedElements || ' 許容=' || allowed AS detail
FROM ng_quota

UNION ALL

SELECT
    'ng_data_instruction' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    reason || ' ' || dataId || ' ' || detail AS detail
FROM ng_data_instruction

UNION ALL

SELECT
    'ng_oracle_format' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    reason || ' ' || detail AS detail
FROM ng_oracle_format

UNION ALL

SELECT
    'ng_oracle_vocab' AS ngName,
    caseNo AS caseNo,
    '-' AS targetId,
    reason || ' ' || detail AS detail
FROM ng_oracle_vocab

UNION ALL

SELECT
    'ng_oracle_candidate' AS ngName,
    caseNo AS caseNo,
    targetId AS targetId,
    reason || ' ' || detail AS detail
FROM ng_oracle_candidate

UNION ALL

SELECT
    'ng_oracle_fd' AS ngName,
    caseNo AS caseNo,
    targetId AS targetId,
    detail AS detail
FROM ng_oracle_fd

UNION ALL

SELECT
    'ng_oracle_rule' AS ngName,
    caseNo AS caseNo,
    targetId AS targetId,
    reason AS detail
FROM ng_oracle_rule

UNION ALL

SELECT
    'ng_oracle_conflict' AS ngName,
    caseNo AS caseNo,
    targetId AS targetId,
    detail AS detail
FROM ng_oracle_conflict
;
