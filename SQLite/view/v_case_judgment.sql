-- ============================================================
-- no.202 v_case_judgment（L4b 判定の確定）
--
-- テスト仕様書の各ケースについて、判定（異常 / 正常 / 不明）と根拠を出す。
-- 規則は、プロンプト（prompt_test_spec_generation.md）の
-- 表8-4（入力ごとの判定）・表8-5（最小の列）・8.9.2（ケースの判定）と同じ。
-- 規則を変えるときは、プロンプトとこのビューの両方を直すこと。
--
-- v_oracle_effective が、この判定から入力拒否（input_rejection）の判定を確定する。
--   異常 … input_rejection / occurs     （FAIL は not_occurs）
--   正常 … input_rejection / not_occurs （FAIL は occurs）
--   不明 … SQL は確定しない（AI の判定をそのまま使う）
--
-- 入力ごとの判定（表8-4。上から順に調べ、最初に当てはまった規則を使う）
--   Y = 観点ID_Y、Z = 観点ID_Z、basis = その入力の Y 候補の根拠（snapi の y_basis）
--    1. Y が _null で終わる、または Z = null で、NULL_RULE が null禁止・空禁止・空白禁止 … 異常
--    2. 同上で、NULL_RULE = null可                                                     … 正常
--    3. 同上で、上記以外                                                               … 不明
--    4. Y が length_empty・array_length_empty、または Z = empty で、
--       emptyExpectation = 異常                                                       … 異常
--    5. Y が length_empty・array_length_empty で、basis = 確定、最小の列が1以上         … 異常
--    6. 同上で、最小の列が0                                                           … 正常
--    7. Y が length_empty・array_length_empty、または Z = empty で、上記以外            … 不明
--    8. Y が _min_minus_1・_max_plus_1 で終わり（digit_min_minus_1 を除く）、basis = 確定 … 異常
--    9. Y = length_min で、軸ラベルが 値、basis = 確定、valueMinInclusive = 0           … 異常
--   10. Y = length_max で、軸ラベルが 値、basis = 確定、valueMaxInclusive = 0           … 異常
--   11. Y が _min・_max・_normal_mid で終わり（digit_min を除く）、basis = 確定           … 正常
--   12. Z = within_definition                                                         … 正常
--   13. 上記以外                                                                      … 不明
--
-- 軸ラベル（プロンプト 4.2）
--   Y の root_id（y から引く）と入力の convModel で決める。
--   value_length … STRING / CHAR は 文字数、NUMBER / DECIMAL は 値、それ以外は 長さ
--   digit_length … 桁数 / array_length … 要素数 /
--   filename_length … ファイル名の文字数 / filevolume_size … ファイル容量
--   入力ごとの判定のため、その入力自身の convModel を使う。
--
-- 最小の列（表8-5）
--   文字数 … lengthMin。空欄なら sizeMin / 要素数 … sizeMin / それ以外 … なし（規則5・6に当てはまらない）
--
-- 境界の列は、ex_ai_input（AI が見た値）と同じく、状態が 確定 のときだけ使う。
--   lengthMin … LENGTH_STATE = 確定 のときの LENGTH_MIN
--   sizeMin   … SIZE_STATE = 確定 のときの SIZE_MIN
--   valueMinInclusive / valueMaxInclusive … VALUE_MIN_STATE / VALUE_MAX_STATE = 確定 のとき
--
-- ケースの判定（8.9.2）
--   対象入力（v_case_target）のすべてが同じ判定（異常、または正常）なら、それをケースの判定とする。
--   根拠は、各入力の根拠を重複を除いて「、」でつないだもの（並びは inputKey の順）。
--   判定が1つでも異なる、不明が1つでもある、または対象入力が無い（通常実行のケース）ときは 不明。
--
-- 出力は spec の全ケース（1ケース1行）。不明のときの根拠は '-'。
--
-- 参照
--   spec_data・v_case_target（対象入力と Y の根拠。snapi 由来）・u_input（NULL_RULE などの入力の属性）・y（root_id）
--   u_input を参照するため L4b に置く。u_input は1回だけ参照する。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_case_judgment AS
WITH ci AS (
    SELECT
        s.CaseNo   AS caseNo,
        s.targetId AS targetId,
        s.観点ID_Y  AS yId,
        s.観点ID_Z  AS zId,
        t.inputKey,
        t.y_basis  AS yBasis,
        i.convModel,
        i.NULL_RULE AS nullRule,
        i.emptyExpectation,
        CASE WHEN i.LENGTH_STATE = '確定' THEN i.LENGTH_MIN END AS lengthMin,
        CASE WHEN i.SIZE_STATE = '確定' THEN i.SIZE_MIN END AS sizeMin,
        CASE WHEN i.VALUE_MIN_STATE = '確定' THEN i.VALUE_MIN_INCLUSIVE END AS valueMinInclusive,
        CASE WHEN i.VALUE_MAX_STATE = '確定' THEN i.VALUE_MAX_INCLUSIVE END AS valueMaxInclusive,
        yr.root_id AS yRoot
    FROM spec_data s
    JOIN v_case_target t
        ON t.caseNo = s.CaseNo
    JOIN u_input i
        ON i.targetId = s.targetId
       AND i.inputKey = t.inputKey
    LEFT JOIN y yr
        ON yr.y_id = s.観点ID_Y
),
lab AS (
    SELECT
        ci.*,
        CASE yRoot
            WHEN 'value_length' THEN
                CASE
                    WHEN convModel IN ('STRING', 'CHAR') THEN '文字数'
                    WHEN convModel IN ('NUMBER', 'DECIMAL') THEN '値'
                    ELSE '長さ'
                END
            WHEN 'digit_length'    THEN '桁数'
            WHEN 'array_length'    THEN '要素数'
            WHEN 'filename_length' THEN 'ファイル名の文字数'
            WHEN 'filevolume_size' THEN 'ファイル容量'
        END AS axisLabel,
        (yId LIKE '%\_null' ESCAPE '\' OR zId = 'null') AS isNullCase,
        (yId IN ('length_empty', 'array_length_empty') OR zId = 'empty') AS isEmptyCase,
        (yId IN ('length_empty', 'array_length_empty')) AS isEmptyY
    FROM ci
),
mn AS (
    SELECT
        lab.*,
        CASE axisLabel
            WHEN '文字数' THEN COALESCE(lengthMin, sizeMin)
            WHEN '要素数' THEN sizeMin
        END AS minValue
    FROM lab
),
per_input AS (
    SELECT
        caseNo,
        targetId,
        inputKey,
        CASE
            WHEN isNullCase AND nullRule IN ('null禁止', '空禁止', '空白禁止')
                THEN '異常|NULL_RULE=' || nullRule
            WHEN isNullCase AND nullRule = 'null可'
                THEN '正常|NULL_RULE=null可'
            WHEN isNullCase
                THEN '不明|-'
            WHEN isEmptyCase AND emptyExpectation = '異常'
                THEN '異常|emptyExpectation=異常'
            WHEN isEmptyY AND yBasis = '確定' AND minValue >= 1
                THEN '異常|確定した' || axisLabel || 'の最小'
            WHEN isEmptyY AND yBasis = '確定' AND minValue = 0
                THEN '正常|確定した' || axisLabel || 'の最小'
            WHEN isEmptyCase
                THEN '不明|-'
            WHEN (yId LIKE '%\_min\_minus\_1' ESCAPE '\' OR yId LIKE '%\_max\_plus\_1' ESCAPE '\')
             AND yId <> 'digit_min_minus_1'
             AND yBasis = '確定'
                THEN '異常|確定した' || COALESCE(axisLabel, '') || 'の境界の外側'
            WHEN yId = 'length_min' AND axisLabel = '値' AND yBasis = '確定' AND valueMinInclusive = 0
                THEN '異常|確定した値の境界の外側'
            WHEN yId = 'length_max' AND axisLabel = '値' AND yBasis = '確定' AND valueMaxInclusive = 0
                THEN '異常|確定した値の境界の外側'
            WHEN (yId LIKE '%\_min' ESCAPE '\' OR yId LIKE '%\_max' ESCAPE '\'
                  OR yId LIKE '%\_normal\_mid' ESCAPE '\')
             AND yId <> 'digit_min'
             AND yBasis = '確定'
                THEN '正常|確定した' || COALESCE(axisLabel, '') || 'の境界の内側'
            WHEN zId = 'within_definition'
                THEN '正常|列挙型の定義内'
            ELSE '不明|-'
        END AS jb
    FROM mn
),
pi AS (
    SELECT
        caseNo,
        targetId,
        inputKey,
        SUBSTR(jb, 1, INSTR(jb, '|') - 1) AS judgment,
        SUBSTR(jb, INSTR(jb, '|') + 1)    AS basis
    FROM per_input
),
agg AS (
    SELECT
        caseNo,
        COUNT(DISTINCT judgment) AS judgmentKinds,
        MAX(judgment)            AS judgment,
        SUM(judgment = '不明')    AS unknownCount
    FROM pi
    GROUP BY caseNo
),
bas AS (
    SELECT
        b.caseNo,
        GROUP_CONCAT(b.basis, '、') AS basis
    FROM (
        SELECT
            caseNo,
            basis,
            MIN(inputKey) AS firstInputKey
        FROM pi
        GROUP BY caseNo, basis
        ORDER BY caseNo, firstInputKey
    ) b
    GROUP BY b.caseNo
)
SELECT
    s.CaseNo   AS caseNo,
    s.targetId AS targetId,
    CASE
        WHEN a.caseNo IS NOT NULL AND a.judgmentKinds = 1 AND a.unknownCount = 0
            THEN a.judgment
        ELSE '不明'
    END AS judgment,
    CASE
        WHEN a.caseNo IS NOT NULL AND a.judgmentKinds = 1 AND a.unknownCount = 0
            THEN b.basis
        ELSE '-'
    END AS basis
FROM spec_data s
LEFT JOIN agg a
    ON a.caseNo = s.CaseNo
LEFT JOIN bas b
    ON b.caseNo = s.CaseNo
;
