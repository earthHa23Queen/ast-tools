-- ============================================================
-- no.189 data_tmp_to_oracle_stub_pattern
--
-- スタブの生成パターンのマスタを、一時表から本体テーブルへ移送する。
-- コード生成の工程で使う。
-- ============================================================

INSERT INTO oracle_stub_pattern (
    n,
    dimension_id,
    pattern_id,
    pattern_name,
    memo
)
SELECT
    CAST(n AS integer),
    dimension_id,
    pattern_id,
    pattern_name,
    memo
FROM oracle_stub_pattern_tmp
ORDER BY CAST(n AS integer)
;
