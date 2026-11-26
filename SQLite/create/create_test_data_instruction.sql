-- ============================================================
-- create_test_data_instruction
--
-- テストデータ指示（v_data_instruction の結果）を保持する表。
-- 投入は data_view_to_test_data_instruction.sql（importTestSpec.sh が実行する）。
-- 列は ex_data_instruction（TestDataInstruction）と同じ。
--
-- 主キーは付けない。
--   (CaseNo, dataId) の重複は ng_data_instruction が検出する対象であり、
--   主キーで投入を止めると検出できなくなるため。
-- ============================================================

CREATE TABLE IF NOT EXISTS test_data_instruction (
    CaseNo TEXT,
    dataId TEXT,
    targetId TEXT,
    dataRole TEXT,
    convModel TEXT,
    mirrorX TEXT,
    mirrorY TEXT,
    mirrorZ TEXT,
    validationMin TEXT,
    validationMax TEXT,
    validationMinInclusive TEXT,
    validationMaxInclusive TEXT,
    validationFraction TEXT,
    nullable INTEGER,
    referenceType TEXT,
    fixedValue TEXT,
    referenceValues TEXT
);
