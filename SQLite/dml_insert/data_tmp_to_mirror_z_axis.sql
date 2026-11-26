-- ============================================================
-- no.39 data_tmp_to_mirror_z_axis
--
-- Z軸カタログ（V2）を一時表から本体テーブルへ移送する。
--
-- V2での変更点
--   ・filetype カテゴリの追加
--   ・z_kind の追加（確定型 / 確定型文脈 / 判断型）
--
-- z_id が 'Nothing' の行は見出し行であり、観点そのものではない。
-- 除外は参照側（r_z_fixed / r_z_judge）で行う。
-- ============================================================

INSERT INTO mirror_z_axis (
    n,
    category_id,
    group_id,
    z_type,
    z_name,
    z_id,
    z_kind,
    variants
)
SELECT
    CAST(n AS integer),
    category_id,
    group_id,
    z_type,
    z_name,
    z_id,
    z_kind,
    variants
FROM mirror_z_axis_tmp
ORDER BY CAST(n AS integer)
;
