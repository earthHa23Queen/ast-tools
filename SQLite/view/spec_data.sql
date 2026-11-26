-- ============================================================
-- no.227 spec_data（L1 全件取得）
--
-- test_spec_data の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- CaseNo を連結した形のテスト仕様書（r_spec_case を data_spec_to_test_spec_data.sql が投入したもの）。
-- ============================================================

CREATE VIEW IF NOT EXISTS spec_data AS
SELECT
    CaseNo,
    targetId,
    大分類,
    中分類,
    小分類,
    観点ID_X,
    観点ID_Y,
    観点ID_Z,
    ケース内容,
    操作手順,
    確認内容,
    確認手順,
    想定結果,
    "想定結果判断基準・判断手順",
    Observation,
    Expected,
    FailureDiscrimination,
    generatorTarget,
    generatorRule,
    予定日,
    実施日,
    実施者,
    実施結果,
    再実施要否,
    再実施判断日,
    再実施判断担当者,
    再実施テスト仕様書ファイル名ないしファイルパス,
    要不要,
    備考
FROM test_spec_data
;
