-- ============================================================
-- no.126 ex_data_instruction（L6 エクスポート）
--
-- JUnit Data Instruction（テストデータ指示）を、決定論で出す。
-- キーは CaseNo + dataId。列は TestDataInstruction（Java 共通ライブラリ）と同じ。
--
-- 本体（ケース × 入力ノードの結合、TARGET / NORMAL、ケースの Y に合わせた境界値の選択）は
-- v_data_instruction（L4b）にある。その結果を importTestSpec.sh が test_data_instruction へ投入し、
-- このビューは、その L1（tdi）を素通しするだけ。
-- 出す単位・各列の意味は v_data_instruction を参照。
--
-- 列
--   CaseNo / dataId / targetId / dataRole / convModel / mirrorX / mirrorY / mirrorZ /
--   validationMin / validationMax / validationMinInclusive / validationMaxInclusive /
--   validationFraction / nullable / referenceType / fixedValue / referenceValues
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_data_instruction AS
SELECT
    CaseNo,
    dataId,
    targetId,
    dataRole,
    convModel,
    mirrorX,
    mirrorY,
    mirrorZ,
    validationMin,
    validationMax,
    validationMinInclusive,
    validationMaxInclusive,
    validationFraction,
    nullable,
    referenceType,
    fixedValue,
    referenceValues
FROM tdi
;
