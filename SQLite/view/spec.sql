-- ============================================================
-- no.61 spec（L1 全件取得）
--
-- test_spec の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- AIが生成し、DBへ取り込んだテスト仕様書。
-- CaseNo は1桁1列（CaseNo_SystemId と18桁）のまま出す。
-- 連結した CaseNo は r_spec_case（L2）が作る。CaseNo を使うビューは、r_spec_case の結果を投入した test_spec_data（spec_data）を参照する。
--
-- 本体テーブルの CHECK 制約は外してあるため、
-- generatorTarget や generatorRule に不整合がある行も含まれ得る。
-- ============================================================

CREATE VIEW IF NOT EXISTS spec AS
SELECT
    CaseNo_SystemId,
    CaseNo_R1,
    CaseNo_R2,
    CaseNo_R3,
    CaseNo_R4,
    CaseNo_F1,
    CaseNo_F2,
    CaseNo_F3,
    CaseNo_F4,
    CaseNo_M1,
    CaseNo_M2,
    CaseNo_M3,
    CaseNo_M4,
    CaseNo_C1,
    CaseNo_C2,
    CaseNo_C3,
    CaseNo_C4,
    CaseNo_S1,
    CaseNo_S2,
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
FROM test_spec
;
