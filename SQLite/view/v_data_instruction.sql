-- ============================================================
-- no.216 v_data_instruction（L4b 軸の適用）
--
-- JUnit Data Instruction（テストデータ指示）の本体。ex_data_instruction が素通しで出す。
-- キーは CaseNo + dataId。列は TestDataInstruction（Java 共通ライブラリ）と同じ。
--
-- 出す単位
--   spec の各ケース（AI が作ったテスト仕様書の行）× そのテスト対象の入力ノード。
--   入力ノード = 引数（inputKind = 'parameter'）と、その型ツリーの展開
--   （inputKind = 'tree'）。DTO 自体は、フィールドへ展開されるため出さない。
--   生成できないノード（UNRESOLVED / PARSE_ERROR）も出さない。
--
-- dataId
--   引数名 + dataPath（例: items / items[] / mapping{key} / request.dbName）
--
-- dataRole
--   TARGET … v_case_target が、そのケースの対象とした入力ノード
--            （ケースの X / Y / Z のうち '-' でないものが、すべて同じ入力の候補に含まれる。
--             エクスポート時点のスナップショット snapi で判定する）
--   NORMAL … 同じ対象の、それ以外の入力ノード
--   TARGET の行にだけ mirrorX / mirrorY / mirrorZ を入れる。他は '-'。
--   X / Y / Z がすべて '-'（通常値のケース）は、TARGET を持たない。
--
-- 境界値（validationMin / validationMax / validationMinInclusive /
--         validationMaxInclusive / validationFraction）
--   出どころ（boundSlot）を1つ選び、そこから取り出す。
--   TARGET で Y を持つ行 … ケースの Y のルート（r_y_root）に合わせる
--     Y の根拠が '既定値' → v_case_target の y_min / y_max
--     value_length    → NUMBER / DECIMAL は VALUE、STRING / CHAR は LENGTH（無ければ SIZE）
--     array_length    → SIZE
--     digit_length    → DIGITS（上限は整数部の桁数。下限は制約として存在しないので '-'。
--                       既定値で埋めると、確定の行に架空の境界が混ざるため）
--     filename_length / filevolume_size → スロットが無いため、常に '既定値'
--   それ以外の行（NORMAL 行・Y を持たない TARGET 行）… convModel で選ぶ
--     NUMBER / DECIMAL → VALUE、STRING / CHAR → LENGTH（無ければ SIZE）、
--     COLLECTION / SET / MAP → SIZE
--   '未解決'・該当なし … '-'（AI に委ねる。lang_data_models の値で代替しない）
--   validationMinInclusive / validationMaxInclusive
--     出どころが VALUE のときだけ、Cleaner の値（1 = 含む / 0 = 含まない / - = 属性なし）。
--     それ以外は '-'。
--   validationFraction
--     DECIMAL で DIGITS が '確定' のとき、小数部の桁数。それ以外は '-'。
--
-- nullable
--   canBeNull（プリミティブは 0）。判定できない（境界値の情報が無い）ノードは 1。
--
-- referenceType   … ノードの型の式（例: List<String>）
-- fixedValue      … 空（値の固定は行わない）
-- referenceValues … enum の列挙子を ' / ' で連結。それ以外は空
--
-- 層
--   u_input（L3）を参照するため L4b に置く。ケースの Y に合わせて境界を選ぶ判断を
--   L6（ex_data_instruction）に置かないため、本体をこのビューに移した。
--
-- 実装上の注意
--   TARGET の判定は v_case_target が行う。候補を再計算しないため、
--   エクスポート後に元データが変わっても判定はぶれない。
--   u_input は1回だけ参照する（CTE b）。
--
-- 注意
--   spec に載っていないケースは出さない。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_data_instruction AS
WITH b AS (
    SELECT
        s.CaseNo,
        i.valueName || i.dataPath AS dataId,
        s.targetId,
        CASE WHEN n.caseNo IS NOT NULL THEN 'TARGET' ELSE 'NORMAL' END AS dataRole,
        i.convModel,
        CASE WHEN n.caseNo IS NOT NULL THEN s.観点ID_X ELSE '-' END AS mirrorX,
        CASE WHEN n.caseNo IS NOT NULL THEN s.観点ID_Y ELSE '-' END AS mirrorY,
        CASE WHEN n.caseNo IS NOT NULL THEN s.観点ID_Z ELSE '-' END AS mirrorZ,
        CASE
            WHEN n.caseNo IS NOT NULL AND yr.root_id IS NOT NULL THEN
                CASE
                    WHEN n.y_basis = '既定値' THEN 'DEFAULT'
                    WHEN yr.root_id = 'value_length' AND i.convModel IN ('NUMBER', 'DECIMAL')
                         AND (i.VALUE_MIN_STATE = '確定' OR i.VALUE_MAX_STATE = '確定') THEN 'VALUE'
                    WHEN yr.root_id = 'value_length' AND i.convModel IN ('STRING', 'CHAR')
                         AND i.LENGTH_STATE = '確定' THEN 'LENGTH'
                    WHEN yr.root_id = 'value_length' AND i.convModel IN ('STRING', 'CHAR')
                         AND i.SIZE_STATE = '確定' THEN 'SIZE'
                    WHEN yr.root_id = 'array_length' AND i.SIZE_STATE = '確定' THEN 'SIZE'
                    WHEN yr.root_id = 'digit_length' AND i.DIGITS_STATE = '確定' THEN 'DIGITS'
                END
            WHEN i.convModel IN ('NUMBER', 'DECIMAL')
                 AND (i.VALUE_MIN_STATE = '確定' OR i.VALUE_MAX_STATE = '確定') THEN 'VALUE'
            WHEN i.convModel IN ('STRING', 'CHAR') AND i.LENGTH_STATE = '確定' THEN 'LENGTH'
            WHEN i.convModel IN ('STRING', 'CHAR') AND i.SIZE_STATE = '確定' THEN 'SIZE'
            WHEN i.convModel IN ('COLLECTION', 'SET', 'MAP') AND i.SIZE_STATE = '確定' THEN 'SIZE'
        END AS boundSlot,
        n.y_min,
        n.y_max,
        i.VALUE_MIN_INT,
        i.VALUE_MIN_DEC,
        i.VALUE_MIN_STATE,
        i.VALUE_MIN_INCLUSIVE,
        i.VALUE_MAX_INT,
        i.VALUE_MAX_DEC,
        i.VALUE_MAX_STATE,
        i.VALUE_MAX_INCLUSIVE,
        i.LENGTH_MIN,
        i.LENGTH_MAX,
        i.SIZE_MIN,
        i.SIZE_MAX,
        i.DIGITS_INTEGER,
        i.DIGITS_FRACTION,
        i.DIGITS_STATE,
        i.canBeNull,
        i.rawType,
        i.typeFqn
    FROM spec_data s
    JOIN u_input i
        ON i.targetId = s.targetId
       AND i.inputKind IN ('parameter', 'tree')
    LEFT JOIN v_case_target n
        ON n.caseNo = s.CaseNo
       AND n.inputKey = i.inputKey
    LEFT JOIN r_y_root yr
        ON yr.y_id = s.観点ID_Y
    WHERE i.isGeneratable = 1
      AND i.generationKind <> 'DTO'
)
SELECT
    CaseNo,
    dataId,
    targetId,
    dataRole,
    convModel,
    mirrorX,
    mirrorY,
    mirrorZ,
    COALESCE(
        CASE boundSlot
            WHEN 'DEFAULT' THEN CAST(y_min AS TEXT)
            WHEN 'VALUE' THEN
                CASE WHEN VALUE_MIN_STATE = '確定'
                    THEN CAST(COALESCE(VALUE_MIN_INT, VALUE_MIN_DEC) AS TEXT)
                END
            WHEN 'LENGTH' THEN CAST(LENGTH_MIN AS TEXT)
            WHEN 'SIZE' THEN CAST(SIZE_MIN AS TEXT)
        END,
        '-'
    ) AS validationMin,
    COALESCE(
        CASE boundSlot
            WHEN 'DEFAULT' THEN CAST(y_max AS TEXT)
            WHEN 'VALUE' THEN
                CASE WHEN VALUE_MAX_STATE = '確定'
                    THEN CAST(COALESCE(VALUE_MAX_INT, VALUE_MAX_DEC) AS TEXT)
                END
            WHEN 'LENGTH' THEN CAST(LENGTH_MAX AS TEXT)
            WHEN 'SIZE' THEN CAST(SIZE_MAX AS TEXT)
            WHEN 'DIGITS' THEN CAST(DIGITS_INTEGER AS TEXT)
        END,
        '-'
    ) AS validationMax,
    CASE
        WHEN boundSlot = 'VALUE' AND VALUE_MIN_STATE = '確定' THEN VALUE_MIN_INCLUSIVE
        ELSE '-'
    END AS validationMinInclusive,
    CASE
        WHEN boundSlot = 'VALUE' AND VALUE_MAX_STATE = '確定' THEN VALUE_MAX_INCLUSIVE
        ELSE '-'
    END AS validationMaxInclusive,
    CASE
        WHEN convModel = 'DECIMAL' AND DIGITS_STATE = '確定' THEN CAST(DIGITS_FRACTION AS TEXT)
        ELSE '-'
    END AS validationFraction,
    COALESCE(canBeNull, 1) AS nullable,
    rawType AS referenceType,
    '' AS fixedValue,
    COALESCE(
        (
            SELECT GROUP_CONCAT(x.enumConstName, ' / ')
            FROM (
                SELECT e.enumConstName
                FROM v_type t
                JOIN r_enum e
                    ON e.filePath = t.filePath
                   AND e.className = t.typeName
                WHERE t.fqn = b.typeFqn
                  AND b.typeFqn <> '-'
                ORDER BY e.enumIndex
            ) x
        ),
        ''
    ) AS referenceValues
FROM b
;
