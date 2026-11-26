-- ============================================================
-- no.203 v_oracle_effective（L4b 判定の確定）
--
-- オラクルの判定の確定値を出す。後工程（仕様書の書き出し、コード生成）は、この確定値を使う。
--
-- 確定の規則
--   ケースの判定（v_case_judgment）が 異常・正常 のとき、入力拒否の判定を SQL が確定する。
--     異常 … input_rejection / occurs     / FAIL は occurs の opposite_id（not_occurs）
--     正常 … input_rejection / not_occurs / FAIL は not_occurs の opposite_id（occurs）
--   AI の判定（v_oracle_judgment）に、観測対象が input_rejection の行があれば、
--     ・seq が最小の行を、SQL の値に置き換える（changeKind = 置換。値が同じなら なし）
--     ・残りの input_rejection の行は、除外する（changeKind = 除外）
--   無ければ、seq を「AI の最大の seq ＋ 1」（判定が無ければ 1）として追加する（changeKind = 追加）。
--   ケースの判定が 不明 のとき、および input_rejection 以外の行は、AI の値をそのまま使う（decidedBy = AI）。
--   ただし AI の行の FAIL の関係は、Expected の関係の opposite_id に置き換える
--   （AI の値と違えば changeKind = FAIL修正。Expected が無いときは置き換えない）。
--
-- 判定の表（test_spec_oracle_line）は UPDATE しない。
-- AI が書いた値は aiExpectedRelationId / aiFailureRelationId に残し、
-- 食い違い（changeKind が なし 以外）は ex_oracle_override が記録として出す（ng にはしない）。
--
-- 列
--   caseNo / targetId / seq
--   observationId / expectedRelationId / failureRelationId … 確定値
--   decidedBy  … AI / SQL
--   changeKind … なし / 置換 / 追加 / 除外 / FAIL修正
--   aiExpectedRelationId / aiFailureRelationId … AI が書いた値（追加の行は NULL）
--   basis … SQL が確定した行は「ケースの判定:根拠」。それ以外は '-'
--
-- 除外の行も出力する（記録のため）。確定値として使う側（v_oracle_text など）が除外を除く。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_oracle_effective AS
WITH cj AS (
    SELECT
        c.caseNo,
        c.targetId,
        c.judgment,
        c.basis,
        CASE c.judgment WHEN '異常' THEN 'occurs' ELSE 'not_occurs' END AS sqlExpected
    FROM v_case_judgment c
    WHERE c.judgment IN ('異常', '正常')
),
cjr AS (
    SELECT
        cj.caseNo,
        cj.targetId,
        cj.judgment || ':' || cj.basis AS basis,
        cj.sqlExpected,
        r.opposite_id AS sqlFailure
    FROM cj
    LEFT JOIN r_ovoc_relation r
        ON r.vocab_id = cj.sqlExpected
),
j AS (
    SELECT
        caseNo,
        targetId,
        seq,
        observationId,
        expectedRelationId,
        failureRelationId
    FROM v_oracle_judgment
),
ai AS (
    SELECT
        j.*,
        CASE WHEN j.observationId = 'input_rejection'
             THEN ROW_NUMBER() OVER (
                      PARTITION BY j.caseNo, (j.observationId = 'input_rejection')
                      ORDER BY j.seq)
        END AS irRank
    FROM j
),
mx AS (
    SELECT
        caseNo,
        MAX(seq) AS maxSeq,
        SUM(observationId = 'input_rejection') AS irCount
    FROM j
    GROUP BY caseNo
)
-- AI の判定の行（置換・除外・そのまま）
SELECT
    a.caseNo,
    a.targetId,
    a.seq,
    a.observationId,
    CASE WHEN c.caseNo IS NOT NULL AND a.irRank = 1
         THEN c.sqlExpected
         ELSE a.expectedRelationId
    END AS expectedRelationId,
    CASE WHEN c.caseNo IS NOT NULL AND a.irRank = 1
         THEN c.sqlFailure
         WHEN (c.caseNo IS NULL OR a.irRank IS NULL) AND ro.opposite_id IS NOT NULL
         THEN ro.opposite_id
         ELSE a.failureRelationId
    END AS failureRelationId,
    CASE WHEN c.caseNo IS NOT NULL AND a.irRank IS NOT NULL
         THEN 'SQL'
         ELSE 'AI'
    END AS decidedBy,
    CASE
        WHEN c.caseNo IS NULL OR a.irRank IS NULL THEN
            CASE WHEN ro.opposite_id IS NOT NULL
                  AND a.failureRelationId IS NOT ro.opposite_id THEN 'FAIL修正'
                 ELSE 'なし'
            END
        WHEN a.irRank > 1 THEN '除外'
        WHEN a.expectedRelationId IS c.sqlExpected
         AND a.failureRelationId IS c.sqlFailure THEN 'なし'
        ELSE '置換'
    END AS changeKind,
    a.expectedRelationId AS aiExpectedRelationId,
    a.failureRelationId  AS aiFailureRelationId,
    CASE WHEN c.caseNo IS NOT NULL AND a.irRank IS NOT NULL
         THEN c.basis
         ELSE '-'
    END AS basis
FROM ai a
LEFT JOIN cjr c
    ON c.caseNo = a.caseNo
LEFT JOIN r_ovoc_relation ro
    ON ro.vocab_id = a.expectedRelationId

UNION ALL

-- SQL が追加する行（AI が input_rejection を書いていない、異常・正常のケース）
SELECT
    c.caseNo,
    c.targetId,
    COALESCE(m.maxSeq, 0) + 1 AS seq,
    'input_rejection'         AS observationId,
    c.sqlExpected             AS expectedRelationId,
    c.sqlFailure              AS failureRelationId,
    'SQL'                     AS decidedBy,
    '追加'                     AS changeKind,
    NULL                      AS aiExpectedRelationId,
    NULL                      AS aiFailureRelationId,
    c.basis
FROM cjr c
LEFT JOIN mx m
    ON m.caseNo = c.caseNo
WHERE COALESCE(m.irCount, 0) = 0
;
