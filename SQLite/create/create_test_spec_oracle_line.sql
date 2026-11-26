-- ============================================================
-- no.185 create_test_spec_oracle_line
--
-- テスト仕様書の3列（Observation / Expected / FailureDiscrimination）を、
-- 1行ずつに分解したもの。AI が書いた値をそのまま持つ。
--
-- 3列の書式は「n. ID」を改行で区切ったもの。n が判定の連番（seq）になる。
--   1. return_value
--   2. exception
--
-- 投入は dml_insert/data_spec_to_test_spec_oracle.sql
-- （importTestSpec.sh が test_spec の取込の直後に実行する。DELETE 後 INSERT）。
-- 文字列の分解は、その SQL の1か所だけで行い、ビューでは分解しない。
--
-- この表は UPDATE しない。
-- SQL が確定する値（v_oracle_effective）と AI の値の食い違いは、
-- ex_oracle_override が記録として出す。
--
-- 分解できない行は、seq / vocabId を NULL、parseOk を 0 にして残す
-- （ng_oracle_format が検出する）。
-- ============================================================

DROP TABLE IF EXISTS test_spec_oracle_line;

CREATE TABLE test_spec_oracle_line (
    CaseNo      TEXT NOT NULL,
    columnKind  TEXT NOT NULL CHECK (columnKind IN ('OBSERVATION', 'EXPECTED', 'FAILURE')),
    lineNo      INTEGER NOT NULL,  -- セルの中の行の位置（1始まり。空行は数えない）
    seq         INTEGER,           -- 「n.」の番号。分解できないときは NULL
    vocabId     TEXT,              -- ID。分解できないときは NULL
    rawLine     TEXT NOT NULL,     -- 分解前の行（前後の空白を除いたもの）
    parseOk     INTEGER NOT NULL CHECK (parseOk IN (0, 1)),

    PRIMARY KEY (CaseNo, columnKind, lineNo)
);
