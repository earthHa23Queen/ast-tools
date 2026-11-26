-- ============================================================
-- no.26 create_test_spec（CHECK制約を外した版）
--
-- AIが生成したテスト仕様書を保持する。
-- 列構成は test-spec-format.md に従う。
--
-- 【変更点】旧版にあった CHECK 制約を外した。
--   ・generatorTarget = targetId
--   ・generatorRule = 'X=' || 観点ID_X || '|Y=' || ... の形式
--
-- 理由
--   取込時点で弾かれると、何が不整合だったのかを追えないまま止まる。
--   これらの不整合は検証の対象そのもの（ng_generator_target /
--   ng_generator_rule）であるため、取り込んだうえで検出する。
--
-- targetId は AST・Cleaner・SQLite VIEW が生成したテスト対象の
-- 一意識別子であり、テスト仕様書・Data Generator・テストデータ・
-- テストコードを接続する契約キーである。
-- AIはこれを変更・新規生成・要約してはならない。
-- ============================================================

CREATE TABLE IF NOT EXISTS test_spec (
    -- CaseNo（F102 の構造。規則は Docs/10_DataMaster/case_no_rule.md）
    --   {CaseNo_SystemId}_{R1..R4}-{F1..F4}-{M1..M4}-{C1..C4}_{S1S2}
    -- テスト仕様書の取込時に SQL が採番し、1桁1列で持つ（data_tmp_to_test_spec.sql）。
    -- CaseNo の文字列の列は持たない。連結は r_spec_case（L2）が行う。
    -- テスト仕様書生成 AI が付けた CaseNo は test_spec_tmp にだけ入り、ここには持たない。
    CaseNo_SystemId TEXT NOT NULL,  -- システムID（v_config の case_no_prefix）
    CaseNo_R1 INTEGER NOT NULL CHECK (CaseNo_R1 BETWEEN 0 AND 9),  -- RRRR：FFFF の上の桁
    CaseNo_R2 INTEGER NOT NULL CHECK (CaseNo_R2 BETWEEN 0 AND 9),
    CaseNo_R3 INTEGER NOT NULL CHECK (CaseNo_R3 BETWEEN 0 AND 9),
    CaseNo_R4 INTEGER NOT NULL CHECK (CaseNo_R4 BETWEEN 0 AND 9),
    CaseNo_F1 INTEGER NOT NULL CHECK (CaseNo_F1 BETWEEN 0 AND 9),  -- FFFF：ソースファイル
    CaseNo_F2 INTEGER NOT NULL CHECK (CaseNo_F2 BETWEEN 0 AND 9),
    CaseNo_F3 INTEGER NOT NULL CHECK (CaseNo_F3 BETWEEN 0 AND 9),
    CaseNo_F4 INTEGER NOT NULL CHECK (CaseNo_F4 BETWEEN 0 AND 9),
    CaseNo_M1 INTEGER NOT NULL CHECK (CaseNo_M1 BETWEEN 0 AND 9),  -- MMMM：メソッド（targetId）
    CaseNo_M2 INTEGER NOT NULL CHECK (CaseNo_M2 BETWEEN 0 AND 9),
    CaseNo_M3 INTEGER NOT NULL CHECK (CaseNo_M3 BETWEEN 0 AND 9),
    CaseNo_M4 INTEGER NOT NULL CHECK (CaseNo_M4 BETWEEN 0 AND 9),
    CaseNo_C1 INTEGER NOT NULL CHECK (CaseNo_C1 BETWEEN 0 AND 9),  -- CCCC：テストケース
    CaseNo_C2 INTEGER NOT NULL CHECK (CaseNo_C2 BETWEEN 0 AND 9),
    CaseNo_C3 INTEGER NOT NULL CHECK (CaseNo_C3 BETWEEN 0 AND 9),
    CaseNo_C4 INTEGER NOT NULL CHECK (CaseNo_C4 BETWEEN 0 AND 9),
    CaseNo_S1 INTEGER NOT NULL DEFAULT 0 CHECK (CaseNo_S1 BETWEEN 0 AND 9),  -- SS：挿入用（SQL の採番では 00）
    CaseNo_S2 INTEGER NOT NULL DEFAULT 0 CHECK (CaseNo_S2 BETWEEN 0 AND 9),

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

    -- オラクルの観点。マスタ（oracle_vocabulary）の ID を「n. ID」の改行区切りで持つ。
    -- n が判定の連番。分解は data_spec_to_test_spec_oracle.sql が行う。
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

    -- 要 / 不要。人だけが記入する（テスト仕様書生成 AI も、取込の SQL も記入しない）。
    要不要 TEXT NOT NULL DEFAULT '-',

    備考 TEXT NOT NULL DEFAULT '-',

    PRIMARY KEY (
        CaseNo_R1, CaseNo_R2, CaseNo_R3, CaseNo_R4,
        CaseNo_F1, CaseNo_F2, CaseNo_F3, CaseNo_F4,
        CaseNo_M1, CaseNo_M2, CaseNo_M3, CaseNo_M4,
        CaseNo_C1, CaseNo_C2, CaseNo_C3, CaseNo_C4,
        CaseNo_S1, CaseNo_S2
    )
);
