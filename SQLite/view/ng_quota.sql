-- ============================================================
-- no.141 ng_quota（L5 検証）
--
-- 品質レベルの採用本数（quota）を超えて、X の要素が採用されていないかを検査する。
--
-- 単位は「対象 × conv_model × quality_id」。
--   使われた要素数（X経路）が、quota × 入力数 を超えたら NG。
--   quota は品質レベル・conv_model・quality_id に対する採用本数。
--
-- 対象
--   quota = -1（全件）と、quota の行が無い組み合わせは検査しない。
--   Z経路の要素は、本数枠の外で供給されるため数えない。
--
-- 候補（snapc）は exportAiInput 時点で固定されたスナップショットを使う。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_quota AS
SELECT
    u.targetId,
    u.conv_model,
    u.quality_id,
    u.usedElements,
    u.quota,
    u.inputCount,
    u.quota * u.inputCount AS allowed
FROM (
    SELECT
        c.targetId,
        c.conv_model,
        r.quality_id,
        MAX(c.input_count) AS inputCount,
        COUNT(DISTINCT c.mirrorId) AS usedElements,
        COALESCE(
            (
                SELECT q.quota
                FROM quota q
                WHERE q.quality_level = CAST(
                        (SELECT config_value FROM v_config WHERE config_key = 'quality_level')
                        AS INTEGER)
                  AND q.conv_model = c.conv_model
                  AND q.quality_id = r.quality_id
            ),
            -1
        ) AS quota
    FROM spec_data s
    JOIN snapc c
        ON c.targetId = s.targetId
       AND c.axis = 'X'
       AND c.mirrorId = s.観点ID_X
    JOIN xrank r
        ON r.conv_model = c.conv_model
       AND r.x_id = c.mirrorId
    WHERE c.origin = 'X経路'
    GROUP BY c.targetId, c.conv_model, r.quality_id
) u
WHERE u.quota <> -1
  AND u.usedElements > u.quota * u.inputCount
;
