-- ============================================================
-- no.37 data_tmp_to_mirror_x_axis
--
-- X軸カタログ（V2）を一時表から本体テーブルへ移送する。
--
-- V2では記号を1文字単位に個別化し、型別ルート
-- （numeric_root / datetime_root / filedata_root）を追加している。
-- 列構成自体はV1から変わっていない。
--
-- 絞り込みの単位は leaf_id（ドメイン）であり、
-- leaf_edge_id はそのドメインの要素として供給される。
-- ============================================================

INSERT INTO mirror_x_axis (
    n,
    root_id,
    branch_id,
    leaf_id,
    leaf_edge_id,
    x_id,
    x_name
)
SELECT
    CAST(n AS integer),
    root_id,
    branch_id,
    leaf_id,
    leaf_edge_id,
    x_id,
    x_name
FROM mirror_x_axis_tmp
ORDER BY CAST(n AS integer)
;
