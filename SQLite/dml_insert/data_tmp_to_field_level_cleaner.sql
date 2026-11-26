-- ============================================================
-- no.34 data_tmp_to_field_level_cleaner
--
-- 一時表から本体テーブルへ移送する。
--
-- 注意（このファイル特有の処理）
--   境界値の列は、整数と小数が排他のため、使わない側が空文字で出力される。
--   空文字のまま CAST すると 0 になり、実際の値 0 と区別できなくなるため、
--   NULLIF で空文字を NULL に変換してから CAST する。
--
--   対象: VALUE_MIN_INT / VALUE_MIN_DEC / VALUE_MAX_INT / VALUE_MAX_DEC /
--         LENGTH_MIN / LENGTH_MAX / SIZE_MIN / SIZE_MAX /
--         DIGITS_INTEGER / DIGITS_FRACTION
--
--   小数（*_DEC）は文字列のまま保持する。浮動小数点へ変換すると
--   境界値がずれる可能性があるため。
-- ============================================================

INSERT INTO field_level_cleaner (
    n,
    filePath,
    className,
    methodName,
    process1,
    argIndex,
    fieldKind,
    fieldName,
    fieldType,
    isFinal,
    isVarArgs,
    rawAnnotations,
    annotationState,
    VALUE_MIN_INT,
    VALUE_MIN_DEC,
    VALUE_MIN_STATE,
    VALUE_MIN_SOURCE,
    VALUE_MIN_INCLUSIVE,
    VALUE_MAX_INT,
    VALUE_MAX_DEC,
    VALUE_MAX_STATE,
    VALUE_MAX_SOURCE,
    VALUE_MAX_INCLUSIVE,
    LENGTH_MIN,
    LENGTH_MAX,
    LENGTH_STATE,
    LENGTH_SOURCE,
    SIZE_MIN,
    SIZE_MAX,
    SIZE_STATE,
    SIZE_SOURCE,
    DIGITS_INTEGER,
    DIGITS_FRACTION,
    DIGITS_STATE,
    DIGITS_SOURCE,
    NULL_RULE,
    NULL_RULE_SOURCE,
    HAS_GROUPS,
    GROUPS_VALUE,
    BIND_REQUIRED,
    BIND_DEFAULT_VALUE,
    objectRootId,
    isStatic,
    accessModifier
)
SELECT
    CAST(n AS integer),
    filePath,
    className,
    methodName,
    CAST(process1 AS integer),
    CAST(argIndex AS integer),
    fieldKind,
    fieldName,
    fieldType,
    CAST(isFinal AS integer),
    CAST(isVarArgs AS integer),
    rawAnnotations,
    annotationState,

    CAST(NULLIF(VALUE_MIN_INT, '') AS integer),
    NULLIF(VALUE_MIN_DEC, ''),
    VALUE_MIN_STATE,
    VALUE_MIN_SOURCE,
    VALUE_MIN_INCLUSIVE,

    CAST(NULLIF(VALUE_MAX_INT, '') AS integer),
    NULLIF(VALUE_MAX_DEC, ''),
    VALUE_MAX_STATE,
    VALUE_MAX_SOURCE,
    VALUE_MAX_INCLUSIVE,

    CAST(NULLIF(LENGTH_MIN, '') AS integer),
    CAST(NULLIF(LENGTH_MAX, '') AS integer),
    LENGTH_STATE,
    LENGTH_SOURCE,

    CAST(NULLIF(SIZE_MIN, '') AS integer),
    CAST(NULLIF(SIZE_MAX, '') AS integer),
    SIZE_STATE,
    SIZE_SOURCE,

    CAST(NULLIF(DIGITS_INTEGER, '') AS integer),
    CAST(NULLIF(DIGITS_FRACTION, '') AS integer),
    DIGITS_STATE,
    DIGITS_SOURCE,

    NULL_RULE,
    NULL_RULE_SOURCE,
    CAST(HAS_GROUPS AS integer),
    GROUPS_VALUE,
    BIND_REQUIRED,
    BIND_DEFAULT_VALUE,
    CAST(objectRootId AS integer),
    CAST(isStatic AS integer),
    accessModifier
FROM field_level_cleaner_tmp
ORDER BY CAST(n AS integer)
;
