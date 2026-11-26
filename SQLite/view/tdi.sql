-- ============================================================
-- no.228 tdi（L1 全件取得）
--
-- test_data_instruction の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- テストデータ指示（v_data_instruction の結果を data_view_to_test_data_instruction.sql が投入したもの）。
-- ex_data_instruction（L6）が素通しで出す。
-- ============================================================

CREATE VIEW IF NOT EXISTS tdi AS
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
FROM test_data_instruction
;
