-- ============================================================
-- no.50 flc（L1 全件取得）
--
-- field_level_cleaner の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- fieldKind で種別を区別する。
--   field     : クラス・record のフィールド
--   parameter : メソッド・コンストラクタの引数（process1 と argIndex を持つ）
--
-- 境界値の列は、整数と小数が排他で、使わない側は NULL。
-- *_STATE が '確定' のときだけ、境界値ケースを生成してよい。
-- ============================================================

CREATE VIEW IF NOT EXISTS flc AS
SELECT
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
FROM field_level_cleaner
;
