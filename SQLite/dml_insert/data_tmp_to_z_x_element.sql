-- ============================================================
-- no.43 data_tmp_to_z_x_element
--
-- Z軸の観点が要求するX軸の要素の対応を、一時表から本体テーブルへ移送する。
--
-- 供給のタイミングは z_kind によって異なるが、表の構造は同じ。
--   確定型・確定型文脈 … 適用が決まった時点で決定論的に供給する
--   判断型             … AIが適用を選んだ場合にのみ供給する
--
-- z_id と x_id は1対多。
-- ============================================================

INSERT INTO z_x_element (
    n,
    z_id,
    x_id,
    memo
)
SELECT
    CAST(n AS integer),
    z_id,
    x_id,
    memo
FROM z_x_element_tmp
ORDER BY CAST(n AS integer)
;
