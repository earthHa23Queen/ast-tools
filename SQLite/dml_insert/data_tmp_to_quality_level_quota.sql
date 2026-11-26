-- ============================================================
-- quality_level_quota_tmp → quality_level_quota（マスタ移送）
-- ============================================================

INSERT INTO quality_level_quota (
    n, quality_level, conv_model, quality_id, quota, memo
)
SELECT
    CAST(n AS integer),
    CAST(quality_level AS integer),
    conv_model,
    CAST(quality_id AS integer),
    CAST(quota AS integer),
    memo
FROM quality_level_quota_tmp
ORDER BY CAST(n AS integer)
;
