-- ============================================================
-- no.183 create_oracle_stub_pattern
--
-- スタブの生成パターンのマスタ（Docs/10_DataMaster/oracle_stub_pattern.csv）。
--   S1_response_shape … 応答の形（値を返す、例外を投げる など）
--   S2_stub_value     … スタブ固有の値（識別用の値、null など）
--   S3_exception      … 例外（検査例外、実行時例外 など）
--
-- コード生成の工程で使う。マスタの取り込みを一括で行うため、ここで作る。
-- ============================================================

CREATE TABLE IF NOT EXISTS oracle_stub_pattern (
    n                INTEGER PRIMARY KEY,
    dimension_id     TEXT,  -- S1_response_shape / S2_stub_value / S3_exception
    pattern_id       TEXT,
    pattern_name     TEXT,
    memo             TEXT
);
