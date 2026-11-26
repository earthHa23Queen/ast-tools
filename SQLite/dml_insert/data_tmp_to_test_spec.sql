-- ============================================================
-- no.44 data_tmp_to_test_spec
--
-- AIが生成したテスト仕様書を、一時表から本体テーブルへ移送する。
-- このとき CaseNo を SQL が採番する（規則は Docs/10_DataMaster/case_no_rule.md）。
--
-- CaseNo の採番
--   テスト仕様書生成 AI が付けた CaseNo（test_spec_tmp.CaseNo）は廃止する。
--   検査もしない（重複していても、そのまま取り込む）。
--
--   形式 {システムID}_{RRRR}-{FFFF}-{MMMM}-{CCCC}_{SS}
--   システムID … v_config の case_no_prefix（未設定は 'TEMP'）
--   RRRR … FFFF の上の桁。普段は 0000。ソースファイルが 9999 を超えたら1つ進め、FFFF を 0001 から振り直す
--   FFFF … テスト仕様書に現れたソースファイル（targetId の filePath）を、
--          AST の出現順（mlc の n の最小値）に 0001 から振る
--   MMMM … ソースファイルの中で、テスト仕様書に現れたメソッド（targetId）を、
--          AST の出現順（targetId ごとの mlc の n の最小値）に 0001 から振る。ファイルが切り替わったら 0001 に戻す
--   CCCC … メソッドの中で、テストケースを観点 ID の順に 0001 から振る。メソッドが切り替わったら 0001 に戻す
--          観点 ID の順 … 観点ID_X・観点ID_Y・観点ID_Z の、それぞれのカタログ（x / y / z）の n の順。
--                          '-'（軸を指定しない）は各軸で先頭。
--                          同じ (targetId, X, Y, Z) の行どうしは、test_spec_tmp の rowid（CSV の行の順）
--   SS   … 00
--
--   値は1桁1列（CaseNo_R1〜R4 / F1〜F4 / M1〜M4 / C1〜C4 / S1〜S2）で入れる。
--   連結した CaseNo は r_spec_case（L2）が作る。
--
-- その他の列
--   本体の CHECK 制約は外してあるため、
--   generatorTarget や generatorRule に不整合があっても取り込める。
--   不整合は ng_generator_target / ng_generator_rule が検出する。
--   空文字は '-' へ寄せる（本体が NOT NULL DEFAULT '-' のため）。
--   オラクルの3列（Observation / Expected / FailureDiscrimination）は、
--   ここでは値をそのまま移すだけで、分解は data_spec_to_test_spec_oracle.sql が行う。
--   要不要は人だけが記入するため、ここでは入れない（既定値 '-'）。
--
-- targetId は ai_target.csv の値をそのまま使う契約キーのため、通常は必ず mlc にある。
-- ============================================================

INSERT INTO test_spec (
    CaseNo_SystemId,
    CaseNo_R1, CaseNo_R2, CaseNo_R3, CaseNo_R4,
    CaseNo_F1, CaseNo_F2, CaseNo_F3, CaseNo_F4,
    CaseNo_M1, CaseNo_M2, CaseNo_M3, CaseNo_M4,
    CaseNo_C1, CaseNo_C2, CaseNo_C3, CaseNo_C4,
    CaseNo_S1, CaseNo_S2,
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
    備考
)
WITH t AS (
    SELECT
        rowid AS rid,
        *,
        COALESCE(NULLIF(観点ID_X, ''), '-') AS xId,
        COALESCE(NULLIF(観点ID_Y, ''), '-') AS yId,
        COALESCE(NULLIF(観点ID_Z, ''), '-') AS zId
    FROM test_spec_tmp
),
-- AST の出現順（Cleaner が振った n）。targetId ごとの最小の n
mo AS (
    SELECT
        filePath || '#' || className || '#' || process1 AS targetId,
        filePath,
        MIN(n) AS methodOrder
    FROM mlc
    GROUP BY filePath, className, process1
),
-- テスト仕様書に現れたメソッドと、そのソースファイル
st AS (
    SELECT DISTINCT
        t.targetId,
        m.filePath,
        m.methodOrder
    FROM t
    LEFT JOIN mo m
        ON m.targetId = t.targetId
),
fo AS (
    SELECT
        filePath,
        MIN(methodOrder) AS fileOrder
    FROM st
    GROUP BY filePath
),
num_file AS (
    SELECT
        filePath,
        ROW_NUMBER() OVER (ORDER BY fileOrder IS NULL, fileOrder, filePath) AS fileNo
    FROM fo
),
num_method AS (
    SELECT
        st.targetId,
        f.fileNo,
        ROW_NUMBER() OVER (
            PARTITION BY f.fileNo
            ORDER BY st.methodOrder IS NULL, st.methodOrder, st.targetId
        ) AS methodNo
    FROM st
    JOIN num_file f
        ON f.filePath IS st.filePath
),
xo AS (SELECT x_id, MIN(n) AS xn FROM x GROUP BY x_id),
yo AS (SELECT y_id, MIN(n) AS yn FROM y GROUP BY y_id),
zo AS (SELECT z_id, MIN(n) AS zn FROM z GROUP BY z_id),
num_case AS (
    SELECT
        t.*,
        m.fileNo,
        m.methodNo,
        ROW_NUMBER() OVER (
            PARTITION BY t.targetId
            ORDER BY
                CASE WHEN t.xId = '-' THEN 0 ELSE 1 END, xo.xn,
                CASE WHEN t.yId = '-' THEN 0 ELSE 1 END, yo.yn,
                CASE WHEN t.zId = '-' THEN 0 ELSE 1 END, zo.zn,
                t.rid
        ) AS caseSeq
    FROM t
    JOIN num_method m
        ON m.targetId = t.targetId
    LEFT JOIN xo ON xo.x_id = t.xId
    LEFT JOIN yo ON yo.y_id = t.yId
    LEFT JOIN zo ON zo.z_id = t.zId
),
dg AS (
    SELECT
        c.*,
        printf('%04d', (c.fileNo - 1) / 9999)     AS r4,
        printf('%04d', (c.fileNo - 1) % 9999 + 1) AS f4,
        printf('%04d', c.methodNo)                AS m4,
        printf('%04d', c.caseSeq)                 AS c4
    FROM num_case c
)
SELECT
    COALESCE(
        (SELECT config_value FROM v_config WHERE config_key = 'case_no_prefix'),
        'TEMP'
    ),
    CAST(SUBSTR(r4, 1, 1) AS INTEGER), CAST(SUBSTR(r4, 2, 1) AS INTEGER),
    CAST(SUBSTR(r4, 3, 1) AS INTEGER), CAST(SUBSTR(r4, 4, 1) AS INTEGER),
    CAST(SUBSTR(f4, 1, 1) AS INTEGER), CAST(SUBSTR(f4, 2, 1) AS INTEGER),
    CAST(SUBSTR(f4, 3, 1) AS INTEGER), CAST(SUBSTR(f4, 4, 1) AS INTEGER),
    CAST(SUBSTR(m4, 1, 1) AS INTEGER), CAST(SUBSTR(m4, 2, 1) AS INTEGER),
    CAST(SUBSTR(m4, 3, 1) AS INTEGER), CAST(SUBSTR(m4, 4, 1) AS INTEGER),
    CAST(SUBSTR(c4, 1, 1) AS INTEGER), CAST(SUBSTR(c4, 2, 1) AS INTEGER),
    CAST(SUBSTR(c4, 3, 1) AS INTEGER), CAST(SUBSTR(c4, 4, 1) AS INTEGER),
    0, 0,
    targetId,
    COALESCE(NULLIF(大分類, ''), '-'),
    COALESCE(NULLIF(中分類, ''), '-'),
    COALESCE(NULLIF(小分類, ''), '-'),
    xId,
    yId,
    zId,
    COALESCE(NULLIF(ケース内容, ''), '-'),
    COALESCE(NULLIF(操作手順, ''), '-'),
    COALESCE(NULLIF(確認内容, ''), '-'),
    COALESCE(NULLIF(確認手順, ''), '-'),
    COALESCE(NULLIF(想定結果, ''), '-'),
    COALESCE(NULLIF("想定結果判断基準・判断手順", ''), '-'),
    COALESCE(NULLIF(Observation, ''), '-'),
    COALESCE(NULLIF(Expected, ''), '-'),
    COALESCE(NULLIF(FailureDiscrimination, ''), '-'),
    COALESCE(NULLIF(generatorTarget, ''), '-'),
    COALESCE(NULLIF(generatorRule, ''), '-'),
    COALESCE(NULLIF(予定日, ''), '-'),
    COALESCE(NULLIF(実施日, ''), '-'),
    COALESCE(NULLIF(実施者, ''), '-'),
    COALESCE(NULLIF(実施結果, ''), '-'),
    COALESCE(NULLIF(再実施要否, ''), '-'),
    COALESCE(NULLIF(再実施判断日, ''), '-'),
    COALESCE(NULLIF(再実施判断担当者, ''), '-'),
    COALESCE(NULLIF(再実施テスト仕様書ファイル名ないしファイルパス, ''), '-'),
    COALESCE(NULLIF(備考, ''), '-')
FROM dg
ORDER BY fileNo, methodNo, caseSeq
;
