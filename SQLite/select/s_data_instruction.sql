-- ============================================================
-- no.144 s_data_instruction
--
-- JUnit Data Instruction のエクスポート。
-- 実行: exportDataInstruction.sh
-- 出力: 列は TestDataInstruction（Java 共通ライブラリ）と同じ。
--       キーは CaseNo + dataId。
--
-- 並びは CaseNo → dataId の順に固定する。
-- ============================================================

SELECT *
FROM ex_data_instruction
ORDER BY
    CaseNo,
    dataId
;
