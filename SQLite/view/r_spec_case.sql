-- ============================================================
-- no.215 r_spec_case（L2 特殊行の抽出）
--
-- テスト仕様書（spec）に、CaseNo を連結して付ける。
-- 同じ行の列の連結だけで、ほかの表は結合しない。
--
-- CaseNo の形式（F102。規則は Docs/10_DataMaster/case_no_rule.md）
--   {CaseNo_SystemId}_{R1R2R3R4}-{F1F2F3F4}-{M1M2M3M4}-{C1C2C3C4}_{S1S2}
--   例: APP-MNG-01_0000-0001-0003-0004_00
--
-- CaseNo を使うビューは、spec ではなく、このビューを参照する。
-- 出力は spec の全列（CaseNo の部品の列を除く）に、CaseNo を先頭に加えたもの。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_spec_case AS
SELECT
    CaseNo_SystemId || '_' ||
        CaseNo_R1 || CaseNo_R2 || CaseNo_R3 || CaseNo_R4 || '-' ||
        CaseNo_F1 || CaseNo_F2 || CaseNo_F3 || CaseNo_F4 || '-' ||
        CaseNo_M1 || CaseNo_M2 || CaseNo_M3 || CaseNo_M4 || '-' ||
        CaseNo_C1 || CaseNo_C2 || CaseNo_C3 || CaseNo_C4 || '_' ||
        CaseNo_S1 || CaseNo_S2 AS CaseNo,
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
FROM spec
;
