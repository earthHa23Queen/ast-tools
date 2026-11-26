-- ============================================================
-- no.188 data_tmp_to_oracle_observation_relation
--
-- 観測対象 × 関係の、許される組み合わせのマスタを、
-- 一時表から本体テーブルへ移送する。
-- ============================================================

INSERT INTO oracle_observation_relation (
    n,
    observation_id,
    relation_id,
    memo
)
SELECT
    CAST(n AS integer),
    observation_id,
    relation_id,
    memo
FROM oracle_observation_relation_tmp
ORDER BY CAST(n AS integer)
;
