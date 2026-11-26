-- ============================================================
-- no.209 ng_oracle_format（L5 検証）
--
-- テスト仕様書の3列（Observation / Expected / FailureDiscrimination）の書式の崩れを検出する。
-- AI が書いた値（sorl）を検査する。0件が期待値。
--
-- 検出する理由
--   分解できない行 … 「n. ID」の形でない行（parseOk = 0）
--   seq重複        … 同じ列の中で、同じ番号が2回以上ある
--   seq不連続      … 同じ列の番号が、1 から欠けずに並んでいない
--   3列不一致      … ある番号が、3列のすべてにそろっていない
--                    （ある列だけ '-' のまま、などもこれになる）
--
-- 出力は「ケース × 理由」（detail に列・番号・元の行を出す）。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_oracle_format AS
WITH l AS (
    SELECT
        CaseNo,
        columnKind,
        lineNo,
        seq,
        rawLine,
        parseOk
    FROM sorl
),
ok AS (
    SELECT
        CaseNo,
        columnKind,
        seq
    FROM l
    WHERE parseOk = 1
)
SELECT
    l.CaseNo AS caseNo,
    '分解できない行' AS reason,
    l.columnKind || ' ' || l.lineNo || '行目 [' || l.rawLine || ']' AS detail
FROM l
WHERE l.parseOk = 0

UNION ALL

SELECT
    CaseNo AS caseNo,
    'seq重複' AS reason,
    columnKind || ' ' || seq || '. が' || COUNT(*) || '件' AS detail
FROM ok
GROUP BY CaseNo, columnKind, seq
HAVING COUNT(*) > 1

UNION ALL

SELECT
    CaseNo AS caseNo,
    'seq不連続' AS reason,
    columnKind || ' 最小=' || MIN(seq) || ' 最大=' || MAX(seq) || ' 件数=' || COUNT(DISTINCT seq) AS detail
FROM ok
GROUP BY CaseNo, columnKind
HAVING MIN(seq) <> 1
    OR MAX(seq) <> COUNT(DISTINCT seq)

UNION ALL

SELECT
    CaseNo AS caseNo,
    '3列不一致' AS reason,
    seq || '. が ' || GROUP_CONCAT(DISTINCT columnKind) || ' にだけある' AS detail
FROM ok
GROUP BY CaseNo, seq
HAVING COUNT(DISTINCT columnKind) < 3
;
