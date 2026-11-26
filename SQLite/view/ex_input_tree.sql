-- ============================================================
-- no.121 ex_input_tree（L6 エクスポート）
--
-- AI へ渡す DTO 展開のノード1件。
-- 引数の型を、型引数・配列要素・DTO のフィールドへ展開したもの。
-- テスト対象（isTarget = 1）の引数から展開されたノードのみ。
--
-- 列は ex_input と同じ意味。追加の列
--   path     … 根（引数）からの位置。例: $.address.zip / $/TYPE_ARG1
--   depth    … 深さ（根を 1 とする。ここでは 2 以上）
--   nodeKind … TYPE_ARG / KEY / VALUE / ELEMENT / FIELD
--
-- 元は u_input の tree 行（u_type_tree に、FIELD の境界値・null可否を
-- 補ったもの）。境界値の扱いは ex_input と同じ。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_input_tree AS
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
    i.path,
    i.depth,
    i.nodeKind,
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
WHERE i.inputKind = 'tree'
;
