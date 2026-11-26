-- ============================================================
-- no.162 v_axis_list（L4b 軸の適用）
--
-- 入力（inputKey）ごとに、X / Y / Z の候補を1行のリストにまとめる。
-- ex_ai_input が、これを結合するだけで AI 入力にできるようにするためのビュー。
--
-- 候補リスト（区切りは ' / '。候補が無い軸は NULL）
--   xIds / xDetails … x_id の並び / x_id=名称。Z経路の要素は (Zシード:z_id,...) を付ける
--   yIds / yDetails … y_id の並び / y_id(根拠;最小-最大)
--                     根拠 = 確定 / 既定値 / 未解決。
--                     既定値の最小・最大は、実際の制約ではなく、テスト範囲のための
--                     既定値である（上限を超えて例外になるとは限らない）。
--                     未解決は、境界を機械で決められないもの。AI が判断する。
--   zIds / zDetails … z_id の並び / z_id(区分[;Y不要][;シードX:x_id,...])
--                     区分 = 確定型 / 確定型文脈 / 判断型。
--                     Y不要 = injection 系。Y は組み合わせない（観点ID_Y = '-'）。
--                     シードX = その Z が要求する x_id。組み合わせの推奨。
--
-- 実装上の注意
--   v_axis_input は1回だけ参照し、軸ごとに CASE で振り分けて連結する。
--   連結の並びは、集計前の副問い合わせの ORDER BY による。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_axis_list AS
SELECT
    m.inputKey,
    GROUP_CONCAT(CASE WHEN m.axis = 'X' THEN m.mirrorId END, ' / ') AS xIds,
    GROUP_CONCAT(CASE WHEN m.axis = 'X' THEN m.detail END, ' / ') AS xDetails,
    GROUP_CONCAT(CASE WHEN m.axis = 'Y' THEN m.mirrorId END, ' / ') AS yIds,
    GROUP_CONCAT(CASE WHEN m.axis = 'Y' THEN m.detail END, ' / ') AS yDetails,
    GROUP_CONCAT(CASE WHEN m.axis = 'Z' THEN m.mirrorId END, ' / ') AS zIds,
    GROUP_CONCAT(CASE WHEN m.axis = 'Z' THEN m.detail END, ' / ') AS zDetails
FROM (
    SELECT
        inputKey,
        axis,
        mirrorId,
        CASE axis
            WHEN 'X' THEN mirrorId || '=' || name ||
                          CASE WHEN pair <> '-' THEN '(Zシード:' || pair || ')' ELSE '' END
            WHEN 'Y' THEN mirrorId || '(' || y_basis ||
                          CASE WHEN y_min IS NOT NULL OR y_max IS NOT NULL
                               THEN ';' || COALESCE(y_min, '') || '-' || COALESCE(y_max, '')
                               ELSE '' END || ')'
            ELSE mirrorId || '(' || z_kind ||
                 CASE WHEN z_group_id = 'injection' THEN ';Y不要' ELSE '' END ||
                 CASE WHEN pair <> '-' THEN ';シードX:' || pair ELSE '' END || ')'
        END AS detail
    FROM v_axis_input
    ORDER BY inputKey, axis, mirrorId
) m
GROUP BY m.inputKey
;
