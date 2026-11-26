-- ============================================================
-- no.27 create_test_spec_tmp
--
-- AIが生成したテスト仕様書CSVの取込用の一時表。全列 TEXT。
-- 本体（test_spec）には CHECK 制約があるため、
-- 取込時点で弾かれないよう、ここでは制約を付けない。
--
-- 制約違反そのものも検証対象（ng_* が検出する）であるため、
-- 取り込めずにエラーとなるより、取り込んだうえで検証する方がよい。
--
-- 列の並びはテスト仕様書フォーマット（test-spec-format.md）と
-- 完全に一致させること。
-- ============================================================

DROP TABLE IF EXISTS test_spec_tmp;

CREATE TABLE test_spec_tmp (
    CaseNo                                          TEXT,
    targetId                                        TEXT,

    大分類                                            TEXT,
    中分類                                            TEXT,
    小分類                                            TEXT,

    観点ID_X                                         TEXT,
    観点ID_Y                                         TEXT,
    観点ID_Z                                         TEXT,

    ケース内容                                         TEXT,
    操作手順                                           TEXT,
    確認内容                                           TEXT,
    確認手順                                           TEXT,
    想定結果                                           TEXT,
    "想定結果判断基準・判断手順"                            TEXT,

    Observation                                     TEXT,
    Expected                                        TEXT,
    FailureDiscrimination                           TEXT,

    generatorTarget                                 TEXT,
    generatorRule                                   TEXT,

    予定日                                            TEXT,
    実施日                                            TEXT,
    実施者                                            TEXT,
    実施結果                                           TEXT,

    再実施要否                                         TEXT,
    再実施判断日                                        TEXT,
    再実施判断担当者                                     TEXT,
    再実施テスト仕様書ファイル名ないしファイルパス              TEXT,

    備考                                             TEXT
);
