-- ============================================================
-- no.190 data_spec_to_test_spec_oracle
--
-- テスト仕様書の3列（Observation / Expected / FailureDiscrimination）を、
-- 1行ずつに分解して test_spec_oracle_line へ投入する。
-- importTestSpec.sh が、test_spec の取込（data_tmp_to_test_spec.sql）の直後に実行する。
--
-- 3列の書式
--   「n. ID」を改行で区切って並べる。n が判定の連番（seq）になる。
--     1. return_value
--     2. exception
--
-- 分解の規則
--   ・CR は除く。改行（LF）で行に分ける
--   ・各行は、前後の空白・タブを除いてから扱う
--   ・空行は行を作らない（lineNo にも数えない）
--   ・セル全体が '-' のとき（未記入）は、行を作らない
--   ・最初の '.' より前を n、後ろを ID とする
--     n が数字だけで1文字以上、かつ ID が空でなく空白を含まないとき parseOk = 1
--     それ以外は parseOk = 0（seq / vocabId は NULL）。ng_oracle_format が検出する
--
-- CaseNo は、SQL が採番して r_spec_case が連結したものを使う（test_spec は CaseNo の文字列の列を持たない）。
--
-- 文字列の分解は、この SQL の1か所だけで行う。ビューでは分解しない。
-- 実行のたびに全件を入れ替える（DELETE 後 INSERT）。
-- ============================================================

DELETE FROM test_spec_oracle_line;

WITH RECURSIVE
src (CaseNo, columnKind, rest) AS (
    SELECT CaseNo, 'OBSERVATION', REPLACE(Observation, char(13), '') || char(10)
    FROM r_spec_case
    WHERE TRIM(Observation) <> '-'

    UNION ALL

    SELECT CaseNo, 'EXPECTED', REPLACE(Expected, char(13), '') || char(10)
    FROM r_spec_case
    WHERE TRIM(Expected) <> '-'

    UNION ALL

    SELECT CaseNo, 'FAILURE', REPLACE(FailureDiscrimination, char(13), '') || char(10)
    FROM r_spec_case
    WHERE TRIM(FailureDiscrimination) <> '-'
),
split (CaseNo, columnKind, line, rest, pos) AS (
    SELECT CaseNo, columnKind, '', rest, 0
    FROM src

    UNION ALL

    SELECT
        CaseNo,
        columnKind,
        SUBSTR(rest, 1, INSTR(rest, char(10)) - 1),
        SUBSTR(rest, INSTR(rest, char(10)) + 1),
        pos + 1
    FROM split
    WHERE rest <> ''
),
lines AS (
    SELECT
        CaseNo,
        columnKind,
        pos,
        TRIM(line, ' ' || char(9)) AS t
    FROM split
    WHERE pos > 0
      AND TRIM(line, ' ' || char(9)) <> ''
),
parts AS (
    SELECT
        CaseNo,
        columnKind,
        ROW_NUMBER() OVER (PARTITION BY CaseNo, columnKind ORDER BY pos) AS lineNo,
        t,
        CASE WHEN INSTR(t, '.') > 0
             THEN TRIM(SUBSTR(t, 1, INSTR(t, '.') - 1), ' ' || char(9))
        END AS numPart,
        CASE WHEN INSTR(t, '.') > 0
             THEN TRIM(SUBSTR(t, INSTR(t, '.') + 1), ' ' || char(9))
        END AS idPart
    FROM lines
),
judged AS (
    SELECT
        CaseNo,
        columnKind,
        lineNo,
        t,
        numPart,
        idPart,
        CASE
            WHEN numPart IS NOT NULL
             AND numPart <> ''
             AND numPart NOT GLOB '*[^0-9]*'
             AND idPart <> ''
             AND idPart NOT GLOB '*[ ' || char(9) || ']*'
            THEN 1
            ELSE 0
        END AS parseOk
    FROM parts
)
INSERT INTO test_spec_oracle_line (
    CaseNo,
    columnKind,
    lineNo,
    seq,
    vocabId,
    rawLine,
    parseOk
)
SELECT
    CaseNo,
    columnKind,
    lineNo,
    CASE WHEN parseOk = 1 THEN CAST(numPart AS integer) END,
    CASE WHEN parseOk = 1 THEN idPart END,
    t,
    parseOk
FROM judged
ORDER BY CaseNo, columnKind, lineNo
;
