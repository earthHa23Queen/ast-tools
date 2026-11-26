-- ============================================================
-- no.195 sorl（L1 全件取得）
--
-- test_spec_oracle_line（テスト仕様書の3列を1行ずつに分解したもの）の
-- 全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- AI が書いた値そのもの。分解できなかった行（parseOk = 0）も含む。
-- ============================================================

CREATE VIEW IF NOT EXISTS sorl AS
SELECT
    CaseNo,
    columnKind,
    lineNo,
    seq,
    vocabId,
    rawLine,
    parseOk
FROM test_spec_oracle_line
;
