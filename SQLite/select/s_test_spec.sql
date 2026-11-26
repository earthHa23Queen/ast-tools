-- ============================================================
-- no.145 s_test_spec
--
-- テスト仕様書（test_spec_data）のエクスポート。
-- 実行: exportTestSpec.sh
-- 出力: test_spec_validation.csv
--
-- spec_data（test_spec_data）をそのまま出す。
-- CaseNo は、SQL が採番して連結したものを先頭の列に出す。
-- 要不要は備考の前に置く。
--
-- オラクルの3列（Observation / Expected / FailureDiscrimination）と要不要は、
-- importTestSpec.sh（data_spec_to_test_spec_data.sql）が確定値で書き換えた値。
--
-- 並びは CaseNo の順（ソースファイル → メソッド → テストケースの順）とする。
-- ============================================================

SELECT
    s.CaseNo,
    s.targetId,
    s.大分類,
    s.中分類,
    s.小分類,
    s.観点ID_X,
    s.観点ID_Y,
    s.観点ID_Z,
    s.ケース内容,
    s.操作手順,
    s.確認内容,
    s.確認手順,
    s.想定結果,
    s."想定結果判断基準・判断手順",
    s.Observation,
    s.Expected,
    s.FailureDiscrimination,
    s.generatorTarget,
    s.generatorRule,
    s.予定日,
    s.実施日,
    s.実施者,
    s.実施結果,
    s.再実施要否,
    s.再実施判断日,
    s.再実施判断担当者,
    s.再実施テスト仕様書ファイル名ないしファイルパス,
    s.要不要,
    s.備考
FROM spec_data s
ORDER BY s.CaseNo
;
