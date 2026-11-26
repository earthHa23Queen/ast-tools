-- ============================================================
-- no.113 v_axis_y（L4b 軸の適用）
--
-- 入力値ごとに、適用する Y 軸のルートを選び、その観点（y_id）を返す。
--
-- ルートの選択（境界値のスロット × convModel）
--   VALUE_*  × NUMBER / DECIMAL       → value_length（値の範囲）
--   LENGTH_* × STRING / CHAR          → value_length（文字数）
--   SIZE_*   × STRING / CHAR          → value_length（文字数）
--   SIZE_*   × COLLECTION / SET / MAP → array_length（要素数）
--   DIGITS_* × NUMBER / DECIMAL       → digit_length（桁数）
--
--   1つの入力に複数のスロットがあれば、該当するルートすべてを返す。
--   同じルートが複数のスロットから選ばれても、1回だけ返す。
--
-- 根拠（basis）
--   確定   … そのルートのスロットが '確定' のもの（境界値はアノテーション由来）
--            同じルートが複数のスロットから選ばれた場合は、どれか1つでも確定なら 確定
--   未解決 … 確定するスロットが無く、'未解決'（定数参照を解決できない・式）のもの
--            機械では境界を決められないため、候補には残し AI に委ねる（境界値は '-'）。
--   既定値 … スロットがすべて '-'（アノテーションなし）のもの
--            v_default_bound の既定値を境界とする。実際の制約ではない。
--   スロットに '対象外'（groups 付き）を含み、確定・未解決が無いものは、行を返さない。
--   既定値を持たないルート（NUMBER / DECIMAL の value_length）も、行を返さない。
--
-- ファイル（FILE）
--   filename_length / filevolume_size を選ぶ。スロットが無いため状態は常に '-'
--   （ASTが境界値の出どころに未対応。将来対応まで既定値で運用する）。
--
-- 出力列
--   basis  … 確定 / 既定値 / 未解決
--   defMin / defMax … basis が 既定値 のときの既定の境界値（それ以外は NULL）
--
-- y_id の除外
--   ・length_null / array_length_null / digit_null / filename_null など、null系の観点は
--     canBeNull = 0（null不可）の入力には適用しない。
--   ・length_empty は、null系ではないため除外しない
--     （空文字の期待結果は v_null_rule.emptyExpectation で決まる）。
--
-- 実装上の注意
--   u_input は1回だけ参照する。スロットとルートの対応表（d）と結合し、
--   スロットごとの状態を CASE で取り出す。UNION ALL でスロットごとに
--   u_input を参照すると、上流のビューが何重にも展開される。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_axis_y AS
SELECT
    s.inputKey,
    s.inputKind,
    s.targetId,
    s.convModel,
    s.root_id,
    y.y_id,
    y.y_name,
    GROUP_CONCAT(DISTINCT s.slot) AS slots,
    CASE
        WHEN MAX(CASE WHEN s.slotState = '確定' THEN 1 ELSE 0 END) = 1 THEN '確定'
        WHEN MAX(CASE WHEN s.slotState = '未解決' THEN 1 ELSE 0 END) = 1 THEN '未解決'
        ELSE '既定値'
    END AS basis,
    CASE
        WHEN MAX(CASE WHEN s.slotState IN ('確定', '未解決') THEN 1 ELSE 0 END) = 0
        THEN db.defMin
    END AS defMin,
    CASE
        WHEN MAX(CASE WHEN s.slotState IN ('確定', '未解決') THEN 1 ELSE 0 END) = 0
        THEN db.defMax
    END AS defMax
FROM (
    SELECT
        i.inputKey,
        i.inputKind,
        i.targetId,
        i.convModel,
        i.canBeNull,
        d.root_id,
        d.slot,
        CASE d.slot
            WHEN 'VALUE' THEN
                CASE
                    WHEN i.VALUE_MIN_STATE = '未解決' OR i.VALUE_MAX_STATE = '未解決' THEN '未解決'
                    WHEN i.VALUE_MIN_STATE = '確定'   OR i.VALUE_MAX_STATE = '確定'   THEN '確定'
                    ELSE '-'
                END
            WHEN 'LENGTH' THEN i.LENGTH_STATE
            WHEN 'SIZE'   THEN i.SIZE_STATE
            WHEN 'DIGITS' THEN i.DIGITS_STATE
            ELSE '-'
        END AS slotState
    FROM u_input i
    JOIN (
    SELECT 'NUMBER' AS convModel, 'value_length' AS root_id, 'VALUE' AS slot
    UNION ALL
    SELECT 'DECIMAL' AS convModel, 'value_length' AS root_id, 'VALUE' AS slot
    UNION ALL
    SELECT 'STRING' AS convModel, 'value_length' AS root_id, 'LENGTH' AS slot
    UNION ALL
    SELECT 'CHAR' AS convModel, 'value_length' AS root_id, 'LENGTH' AS slot
    UNION ALL
    SELECT 'STRING' AS convModel, 'value_length' AS root_id, 'SIZE' AS slot
    UNION ALL
    SELECT 'CHAR' AS convModel, 'value_length' AS root_id, 'SIZE' AS slot
    UNION ALL
    SELECT 'COLLECTION' AS convModel, 'array_length' AS root_id, 'SIZE' AS slot
    UNION ALL
    SELECT 'SET' AS convModel, 'array_length' AS root_id, 'SIZE' AS slot
    UNION ALL
    SELECT 'MAP' AS convModel, 'array_length' AS root_id, 'SIZE' AS slot
    UNION ALL
    SELECT 'NUMBER' AS convModel, 'digit_length' AS root_id, 'DIGITS' AS slot
    UNION ALL
    SELECT 'DECIMAL' AS convModel, 'digit_length' AS root_id, 'DIGITS' AS slot
    UNION ALL
    SELECT 'FILE' AS convModel, 'filename_length' AS root_id, 'FILENAME' AS slot
    UNION ALL
    SELECT 'FILE' AS convModel, 'filevolume_size' AS root_id, 'FILEVOLUME' AS slot
    ) d
        ON d.convModel = i.convModel
) s
JOIN r_y_root y
    ON y.root_id = s.root_id
LEFT JOIN v_default_bound db
    ON db.convModel = s.convModel
   AND db.root_id = s.root_id
WHERE NOT (
        s.canBeNull = 0
    AND y.y_id IN ('length_null', 'array_length_null', 'digit_null', 'filename_null')
  )
GROUP BY
    s.inputKey,
    s.inputKind,
    s.targetId,
    s.convModel,
    s.root_id,
    y.y_id,
    y.y_name,
    db.defMin,
    db.defMax
HAVING
    MAX(CASE WHEN s.slotState IN ('確定', '未解決') THEN 1 ELSE 0 END) = 1
    OR (
        MAX(CASE WHEN s.slotState = '対象外' THEN 1 ELSE 0 END) = 0
        AND db.defMin IS NOT NULL
    )
;
