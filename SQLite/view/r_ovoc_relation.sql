-- ============================================================
-- no.198 r_ovoc_relation（L2 特殊行の抽出）
--
-- オラクルの語彙のうち、関係（vocab_type = 'RELATION'）を抽出する。
--
-- opposite_id は反対の関係。
-- FailureDiscrimination（FAIL の関係）は、Expected の関係の opposite_id になる
-- （v_oracle_effective が SQL の確定値を作るとき、ng_oracle_fd が検査するときに使う）。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_ovoc_relation AS
SELECT
    n,
    vocab_id,
    vocab_name,
    group_id,
    opposite_id,
    needs_partner
FROM ovoc
WHERE vocab_type = 'RELATION'
;
