-- ============================================================
-- create_test_spec_data
--
-- テスト仕様書（test_spec）を、CaseNo を連結した形（r_spec_case）で持つ表。
-- 投入は data_spec_to_test_spec_data.sql（importTestSpec.sh が実行する）。
-- 列の型・既定値は test_spec と同じ。
-- ============================================================

CREATE TABLE IF NOT EXISTS test_spec_data (
    CaseNo TEXT NOT NULL PRIMARY KEY,

    targetId TEXT NOT NULL,

    大分類 TEXT NOT NULL DEFAULT '-',
    中分類 TEXT NOT NULL DEFAULT '-',
    小分類 TEXT NOT NULL DEFAULT '-',

    観点ID_X TEXT NOT NULL DEFAULT '-',
    観点ID_Y TEXT NOT NULL DEFAULT '-',
    観点ID_Z TEXT NOT NULL DEFAULT '-',

    ケース内容 TEXT NOT NULL DEFAULT '-',
    操作手順 TEXT NOT NULL DEFAULT '-',
    確認内容 TEXT NOT NULL DEFAULT '-',
    確認手順 TEXT NOT NULL DEFAULT '-',
    想定結果 TEXT NOT NULL DEFAULT '-',
    "想定結果判断基準・判断手順" TEXT NOT NULL DEFAULT '-',

    Observation TEXT NOT NULL DEFAULT '-',
    Expected TEXT NOT NULL DEFAULT '-',
    FailureDiscrimination TEXT NOT NULL DEFAULT '-',

    generatorTarget TEXT NOT NULL,
    generatorRule TEXT NOT NULL,

    予定日 TEXT NOT NULL DEFAULT '-',
    実施日 TEXT NOT NULL DEFAULT '-',
    実施者 TEXT NOT NULL DEFAULT '-',
    実施結果 TEXT NOT NULL DEFAULT '-',

    再実施要否 TEXT NOT NULL DEFAULT '-',
    再実施判断日 TEXT NOT NULL DEFAULT '-',
    再実施判断担当者 TEXT NOT NULL DEFAULT '-',
    再実施テスト仕様書ファイル名ないしファイルパス TEXT NOT NULL DEFAULT '-',

    要不要 TEXT NOT NULL DEFAULT '-',

    備考 TEXT NOT NULL DEFAULT '-'
);
