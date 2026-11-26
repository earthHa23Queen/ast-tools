-- ============================================================
-- no.179 create_oracle_vocabulary
--
-- オラクルの語彙のマスタ（Docs/10_DataMaster/oracle_vocabulary.csv）。
-- vocab_type で3種類を区別する。
--   OBSERVATION    … 観測対象（例外、戻り値の値、依存先の呼び出し など）
--   RELATION       … 関係（一致、含む、発生する など）
--   PARTNER_SOURCE … 比較の相手の出どころ（入力データ、固定値 など）
--
-- 関係は、反対の関係（opposite_id）を持つ。
-- FailureDiscrimination（FAIL の関係）は、Expected の関係の opposite_id になる。
--
-- 真偽の列（needs_second_run / needs_partner / requires_basis）は、
-- その種類に性質として存在し得ないとき NULL（CSV では空欄）。
-- ============================================================

CREATE TABLE IF NOT EXISTS oracle_vocabulary (
    n                INTEGER PRIMARY KEY,
    vocab_type       TEXT,     -- OBSERVATION / RELATION / PARTNER_SOURCE
    vocab_id         TEXT,
    vocab_name       TEXT,
    group_id         TEXT,     -- 関係のグループ。該当しないときは '-'
    opposite_id      TEXT,     -- 反対の関係。該当しないときは '-'
    needs_second_run INTEGER,  -- 観測対象：2回目の実行が要るか
    needs_partner    INTEGER,  -- 関係：比較の相手が要るか
    requires_basis   INTEGER,  -- 比較の相手の出どころ：根拠の区分が要るか
    ref_format       TEXT,     -- 比較の相手の出どころ：参照の形
    unit_test_use    TEXT,     -- 観測対象：USE / INTEGRATION_ONLY / MERGED
    memo             TEXT
);
