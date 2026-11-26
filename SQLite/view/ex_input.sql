-- ============================================================
-- no.120 ex_input（L6 エクスポート）
--
-- AI へ渡す入力1件（メソッド・コンストラクタの引数）。
-- 型・境界値・null可否をまとめる。テスト対象（isTarget = 1）の引数のみ。
--
-- 境界値
--   *_STATE が '確定' のものだけを値として出す。
--   '未解決'・'-'・'対象外' の境界値は NULL とする
--   （AI が lang_data_models の値などで補うことを防ぐ）。
--   '未解決' が含まれることは hasUnresolved で分かる。
--
--   valueMin / valueMax は整数と小数のスロットを1列にまとめたもの。
--
-- フィールド（inputKind = 'field'）は、DTO の展開（ex_input_tree）で
-- 扱うため、ここには含めない。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_input AS
SELECT
    i.inputKey,
    i.targetId,
    i.argIndex,
    i.valueName,
    i.rawType,
    i.baseType,
    i.convModel,
    i.typeState,
    i.generationKind,
    i.typeKind,
    i.typeFqn,
    i.isArray,
    i.arrayDepth,
    i.isVarArgs,
    i.isFinal,
    i.hasBoundary,
    i.hasUnresolved,
    CASE WHEN i.VALUE_MIN_STATE = '確定' THEN COALESCE(i.VALUE_MIN_INT, i.VALUE_MIN_DEC) END AS valueMin,
    CASE WHEN i.VALUE_MIN_STATE = '確定' THEN i.VALUE_MIN_INCLUSIVE END AS valueMinInclusive,
    CASE WHEN i.VALUE_MAX_STATE = '確定' THEN COALESCE(i.VALUE_MAX_INT, i.VALUE_MAX_DEC) END AS valueMax,
    CASE WHEN i.VALUE_MAX_STATE = '確定' THEN i.VALUE_MAX_INCLUSIVE END AS valueMaxInclusive,
    CASE WHEN i.LENGTH_STATE = '確定' THEN i.LENGTH_MIN END AS lengthMin,
    CASE WHEN i.LENGTH_STATE = '確定' THEN i.LENGTH_MAX END AS lengthMax,
    CASE WHEN i.SIZE_STATE = '確定' THEN i.SIZE_MIN END AS sizeMin,
    CASE WHEN i.SIZE_STATE = '確定' THEN i.SIZE_MAX END AS sizeMax,
    CASE WHEN i.DIGITS_STATE = '確定' THEN i.DIGITS_INTEGER END AS digitsInteger,
    CASE WHEN i.DIGITS_STATE = '確定' THEN i.DIGITS_FRACTION END AS digitsFraction,
    i.NULL_RULE,
    i.canBeNull,
    i.emptyExpectation
FROM u_input i
JOIN v_target t
    ON t.targetId = i.targetId
   AND t.isTarget = 1
WHERE i.inputKind = 'parameter'
;
