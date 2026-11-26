-- ============================================================
-- no.20 create_x_axis_rank_tmp（CSV取込用の一時表。全列 TEXT）
-- ============================================================

CREATE TABLE IF NOT EXISTS x_axis_rank_tmp (
    n              TEXT,
    conv_model     TEXT,
    root_id        TEXT,
    branch_id      TEXT,
    leaf_id        TEXT,
    leaf_edge_id   TEXT,
    x_id           TEXT,
    quality_id     TEXT,
    rank           TEXT,
    memo           TEXT
);
