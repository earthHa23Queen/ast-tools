-- ============================================================
-- no.201 v_oracle_judgment（L4a 入力の確定）
--
-- AI が書いた判定。
-- sorl（3列を1行ずつに分解したもの）のうち、分解できた行（parseOk = 1）を、
-- (CaseNo, seq) ごとに、観測対象・Expected の関係・FAIL の関係の1行に組み直す。
-- targetId は spec_data（CaseNo を連結した spec を投入した表）から付ける。
--
-- 列
--   observationId      … Observation の列の ID
--   expectedRelationId … Expected の列の ID
--   failureRelationId  … FailureDiscrimination の列の ID
--   ある列に、その seq の行が無いときは NULL。
--
-- 書式の崩れ（seq の重複・欠落、3列の seq の不一致、分解できない行）は、
-- ng_oracle_format が sorl から検出する。
-- 同じ列に同じ seq が重複しているときは、ここでは MAX の1つだけを使う。
--
-- ng_oracle_candidate / ng_oracle_fd / ng_oracle_rule と、
-- v_oracle_effective（確定値）が、この AI の判定を使う。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_oracle_judgment AS
SELECT
    l.CaseNo  AS caseNo,
    s.targetId,
    l.seq,
    MAX(CASE WHEN l.columnKind = 'OBSERVATION' THEN l.vocabId END) AS observationId,
    MAX(CASE WHEN l.columnKind = 'EXPECTED'    THEN l.vocabId END) AS expectedRelationId,
    MAX(CASE WHEN l.columnKind = 'FAILURE'     THEN l.vocabId END) AS failureRelationId
FROM sorl l
JOIN spec_data s
    ON s.CaseNo = l.CaseNo
WHERE l.parseOk = 1
GROUP BY
    l.CaseNo,
    s.targetId,
    l.seq
;
