-- ============================================================
-- data_view_to_test_data_instruction
--
-- テストデータ指示（v_data_instruction）を、test_data_instruction へ投入する。
-- importTestSpec.sh が、test_spec_data の投入（data_spec_to_test_spec_data.sql）の後に実行する
-- （v_data_instruction は spec_data を参照するため）。
-- 実行のたびに全件を入れ替える（DELETE 後 INSERT）。
-- ============================================================

DELETE FROM test_data_instruction;

INSERT INTO test_data_instruction (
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
)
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
FROM v_data_instruction
;
