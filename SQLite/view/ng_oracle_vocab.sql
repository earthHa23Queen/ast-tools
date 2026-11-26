-- ============================================================
-- no.210 ng_oracle_vocab（L5 検証）
--
-- テスト仕様書の3列に書かれた ID が、オラクルの語彙のマスタに合っているかを検査する。
-- AI が書いた値（sorl の分解できた行）を検査する。0件が期待値。
--
-- 検出する理由
--   マスタに無いID              … ovoc に無い ID
--   種類の不一致                … Observation の列に観測対象（OBSERVATION）以外の ID、
--                                 Expected・FailureDiscrimination の列に関係（RELATION）以外の ID
--   単体テストで使わない観測対象 … unit_test_use が USE でない観測対象（INTEGRATION_ONLY・MERGED）
--
-- 出力は「ケース × 行 × 理由」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_oracle_vocab AS
WITH l AS (
    SELECT
        s.CaseNo,
        s.columnKind,
        s.seq,
        s.vocabId,
        v.vocab_type,
        v.unit_test_use
    FROM sorl s
    LEFT JOIN ovoc v
        ON v.vocab_id = s.vocabId
    WHERE s.parseOk = 1
)
SELECT
    CaseNo AS caseNo,
    CASE
        WHEN vocab_type IS NULL THEN 'マスタに無いID'
        WHEN columnKind = 'OBSERVATION' AND vocab_type <> 'OBSERVATION' THEN '種類の不一致'
        WHEN columnKind IN ('EXPECTED', 'FAILURE') AND vocab_type <> 'RELATION' THEN '種類の不一致'
        ELSE '単体テストで使わない観測対象'
    END AS reason,
    columnKind || ' ' || seq || '. ' || vocabId ||
        CASE
            WHEN vocab_type IS NULL THEN ''
            WHEN columnKind = 'OBSERVATION' AND vocab_type = 'OBSERVATION'
                THEN '（unit_test_use=' || COALESCE(unit_test_use, '-') || '）'
            ELSE '（' || vocab_type || '）'
        END AS detail
FROM l
WHERE vocab_type IS NULL
   OR (columnKind = 'OBSERVATION' AND vocab_type <> 'OBSERVATION')
   OR (columnKind IN ('EXPECTED', 'FAILURE') AND vocab_type <> 'RELATION')
   OR (columnKind = 'OBSERVATION' AND vocab_type = 'OBSERVATION'
       AND COALESCE(unit_test_use, '-') <> 'USE')
;
