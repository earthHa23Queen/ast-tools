-- ============================================================
-- no.38 data_tmp_to_mirror_y_axis
--
-- Y軸カタログ（V2）を一時表から本体テーブルへ移送する。
--
-- V2での変更点
--   ・root_id を追加（value / digit / array / filename / filevolume の分離）
--   ・domains_name を y_name へ改名
--
-- root_id と convModel を組み合わせて、適用するYルートを選び分ける。
-- ============================================================

INSERT INTO mirror_y_axis (
    n,
    root_id,
    y_id,
    y_name,
    logic
)
SELECT
    CAST(n AS integer),
    root_id,
    y_id,
    y_name,
    logic
FROM mirror_y_axis_tmp
ORDER BY CAST(n AS integer)
;
