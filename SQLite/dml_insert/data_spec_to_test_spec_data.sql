-- ============================================================
-- data_spec_to_test_spec_data
--
-- テスト仕様書（r_spec_case：CaseNo を連結した test_spec）を、test_spec_data へ投入する。
-- importTestSpec.sh が、test_spec の取込（data_tmp_to_test_spec.sql）の後に実行する。
-- 実行のたびに全件を入れ替える（DELETE 後 INSERT）。
-- 投入の後、オラクルの3列と要不要を確定値（ex_test_spec_oracle）で書き換える（UPDATE）。
-- ============================================================

DELETE FROM test_spec_data;

INSERT INTO test_spec_data (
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
)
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
FROM r_spec_case
ORDER BY CaseNo
;

-- ------------------------------------------------------------
-- オラクルの3列と要不要を、確定値（ex_test_spec_oracle）で書き換える。
--   要不要 … 判定がすべて SQL の確定なら 要、それ以外は 不明。
--   確定値は一度だけ計算して一時表に置き、そこから引く（重いビューを行ごとに評価しないため）。
--   一時表は、このファイルを実行する sqlite3 の接続の中だけで有効。
--   判定が1つも無いケースは '-'（s_test_spec.sql と同じ）。
-- ------------------------------------------------------------
DROP TABLE IF EXISTS temp.oracle_fixed;

CREATE TEMP TABLE oracle_fixed (
    caseNo TEXT NOT NULL PRIMARY KEY,
    Observation TEXT,
    Expected TEXT,
    FailureDiscrimination TEXT,
    要不要 TEXT
);

INSERT INTO temp.oracle_fixed (caseNo, Observation, Expected, FailureDiscrimination, 要不要)
SELECT caseNo, Observation, Expected, FailureDiscrimination, 要不要
FROM ex_test_spec_oracle
;

UPDATE test_spec_data
SET (Observation, Expected, FailureDiscrimination, 要不要) = (
    SELECT
        COALESCE(o.Observation, '-'),
        COALESCE(o.Expected, '-'),
        COALESCE(o.FailureDiscrimination, '-'),
        COALESCE(o.要不要, '不明')
    FROM (SELECT 1) AS dummy
    LEFT JOIN temp.oracle_fixed o
        ON o.caseNo = test_spec_data.CaseNo
)
;

DROP TABLE IF EXISTS temp.oracle_fixed;
