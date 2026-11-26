-- ============================================================
-- no.181 create_oracle_observation_relation
--
-- 観測対象 × 関係の、許される組み合わせのマスタ
-- （Docs/10_DataMaster/oracle_observation_relation.csv）。
--
-- 許される関係は、その反対の関係も許す。
-- ng_oracle_candidate が、AI の書いた（観測対象, Expected の関係）と
-- （観測対象, FAIL の関係）を、この表で検査する。
-- ============================================================

CREATE TABLE IF NOT EXISTS oracle_observation_relation (
    n                INTEGER PRIMARY KEY,
    observation_id   TEXT,  -- oracle_vocabulary.vocab_id（OBSERVATION）
    relation_id      TEXT,  -- oracle_vocabulary.vocab_id（RELATION）
    memo             TEXT
);
