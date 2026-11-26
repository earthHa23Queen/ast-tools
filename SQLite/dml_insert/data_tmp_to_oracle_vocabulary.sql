-- ============================================================
-- no.187 data_tmp_to_oracle_vocabulary
--
-- オラクルの語彙のマスタを、一時表から本体テーブルへ移送する。
--
-- 真偽の列（needs_second_run / needs_partner / requires_basis）は、
-- その種類に性質として存在し得ないとき CSV で空欄になっている。
-- 空欄は NULL のまま移し、0 にはしない。
-- ============================================================

INSERT INTO oracle_vocabulary (
    n,
    vocab_type,
    vocab_id,
    vocab_name,
    group_id,
    opposite_id,
    needs_second_run,
    needs_partner,
    requires_basis,
    ref_format,
    unit_test_use,
    memo
)
SELECT
    CAST(n AS integer),
    vocab_type,
    vocab_id,
    vocab_name,
    group_id,
    opposite_id,
    CAST(NULLIF(needs_second_run, '') AS integer),
    CAST(NULLIF(needs_partner, '') AS integer),
    CAST(NULLIF(requires_basis, '') AS integer),
    ref_format,
    unit_test_use,
    memo
FROM oracle_vocabulary_tmp
ORDER BY CAST(n AS integer)
;
