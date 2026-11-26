-- ============================================================
-- x_axis_rank_tmp → x_axis_rank（マスタ移送）
-- ============================================================

INSERT INTO x_axis_rank (
    n, conv_model, root_id, branch_id, leaf_id, leaf_edge_id, x_id, quality_id, rank, memo
)
SELECT
    CAST(n AS integer),
    conv_model,
    root_id,
    branch_id,
    leaf_id,
    leaf_edge_id,
    x_id,
    CAST(quality_id AS integer),
    CAST(rank AS integer),
    memo
FROM x_axis_rank_tmp
ORDER BY CAST(n AS integer)
;
