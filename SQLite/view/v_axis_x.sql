-- ============================================================
-- no.111 v_axis_x（L4b 軸の適用）
--
-- 入力値ごとに、採用する X 軸の要素（x_id）を絞り込む。
--
-- 絞り込みの流れ
--   1. 入力の convModel で、x_axis_rank から候補の要素を得る
--      （型別の範囲は、rank 表が convModel を持つことで決まる）
--   2. 候補を quality_id ごとに rank 順に並べ、orderNo を振る
--   3. 品質レベルの本数枠（quota）に収まるものを採用する
--        quota = -1 … その観点の要素をすべて採用
--        quota の行が無い組み合わせ … 枠なし（すべて採用）
--
-- 単位は要素（x_id）。採用された要素がそのまま X 経路の要素になる。
--   x_leaf_id      … 要素が属する leaf。leaf を持たない木（日時）は branch
--   x_leaf_edge_id … 要素が属するグループ。グループを持たないものは '-'
--
-- 対象
--   isGeneratable = 1 の入力のみ。UNRESOLVED / PARSE_ERROR は生成できないため除く。
--
-- 参照する設定（v_config）
--   quality_level    … 品質レベル（1〜9）
--
-- 注意
--   x_axis_rank に載っていない要素は、範囲に含まれない。
--   用途を固定するための x_id（hw_delimiter_* / hw_escape_*）は、
--   Z経路（z_x_element）だけで供給する。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_axis_x AS
SELECT
    k.inputKey,
    k.inputKind,
    k.targetId,
    k.convModel,
    k.x_leaf_id,
    k.x_leaf_edge_id,
    k.x_id,
    k.x_name,
    k.root_id,
    k.branch_id,
    k.quality_id,
    k.rank,
    k.orderNo,
    k.quota
FROM (
    SELECT
        i.inputKey,
        i.inputKind,
        i.targetId,
        i.convModel,
        CASE WHEN x.leaf_id <> 'Nothing' THEN x.leaf_id ELSE x.branch_id END AS x_leaf_id,
        CASE WHEN x.leaf_edge_id <> 'Nothing' THEN x.leaf_edge_id ELSE '-' END AS x_leaf_edge_id,
        x.x_id,
        x.x_name,
        x.root_id,
        x.branch_id,
        r.quality_id,
        r.rank,

        ROW_NUMBER() OVER (
            PARTITION BY i.inputKey, r.quality_id
            ORDER BY r.rank, x.n
        ) AS orderNo,

        COALESCE(
            (
                SELECT q.quota
                FROM quota q
                WHERE q.quality_level = CAST(
                        (SELECT config_value FROM v_config WHERE config_key = 'quality_level')
                        AS INTEGER)
                  AND q.conv_model = i.convModel
                  AND q.quality_id = r.quality_id
            ),
            -1
        ) AS quota
    FROM u_input i
    JOIN xrank r
        ON r.conv_model = i.convModel
    JOIN x
        ON x.x_id = r.x_id
    WHERE i.isGeneratable = 1
) k
WHERE k.quota = -1
   OR k.orderNo <= k.quota
;
