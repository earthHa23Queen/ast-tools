-- ============================================================
-- no.76 r_param（L2 特殊行の抽出）
--
-- メソッド・コンストラクタの引数を抽出する（fieldKind = 'parameter'）。
--
-- Cleaner は、引数を method_level の引数行の arg 列から作っている。
-- そのため process1 と argIndex を持ち、オーバーロードでも
-- 取り違えない。
--
-- r_arg との違い
--   r_arg   … method_level 由来。型の式・final・可変長などの構文情報
--   r_param … field_level 由来。境界値スロット・null可否などの制約情報
--   両者は filePath + className + process1 + argIndex で結合できる。
--
-- 境界値のスロットは、整数と小数が排他で、使わない側は NULL。
-- *_STATE が '確定' のときだけ、境界値ケースを生成してよい。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_param AS
SELECT
    filePath,
    className,
    methodName,
    process1,
    argIndex,
    fieldName AS argName,
    fieldType AS argTypeRaw,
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
    objectRootId
FROM flc
WHERE fieldKind = 'parameter'
;
