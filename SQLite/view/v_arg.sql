-- ============================================================
-- no.96 v_arg（L4a 入力の確定）
--
-- 引数1件の完成形。u_input の結合元であり、v_field と列の名前・
-- 並びを完全に揃えている（UNION ALL できる形）。
--
-- 結合の方針
--   土台     … r_arg（method_level 由来。位置が確定しているため、
--              オーバーロードでも取り違えない）
--   境界値   … v_bound（field_level 由来）を
--              filePath + className + process1 + argIndex で結合
--   型       … v_conv を objectRootId で結合
--   null可否 … v_null_rule を inputKey で結合
--
-- field_level 側に行が無い引数（境界値なし・型の木なし）も落とさないよう、
-- すべて LEFT JOIN とする。inputKey は r_arg 側から組み立てる。
--
-- inputKey
--   filePath # className # process1 # arg # argIndex
--   targetId（filePath # className # process1）に '#arg#' と位置を足した形。
--
-- 注意
--   境界値の *_STATE が '確定' のときだけ、境界値ケースを生成してよい
--   （hasBoundary = 1）。'未解決' を lang_data_models で代替しない。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_arg AS
SELECT
    a.filePath || '#' || a.className || '#' || a.process1 || '#arg#' || a.argIndex AS inputKey,
    'parameter' AS inputKind,
    a.filePath || '#' || a.className || '#' || a.process1 AS targetId,
    a.filePath,
    a.className,
    ty.fqn AS ownerFqn,
    a.methodName,
    a.process1,
    a.argIndex,
    a.argName AS valueName,
    a.argIsFinal AS isFinal,
    a.argIsVarArgs AS isVarArgs,
    a.argAnnotationsRaw AS annotationsRaw,

    c.rootId,
    c.rawType,
    c.baseType,
    c.typeSimpleName,
    c.typeFqn,
    c.convModel,
    c.typeState,
    c.typeKind,
    c.generationKind,
    c.isGeneratable,
    c.isArray,
    c.arrayDepth,

    b.VALUE_MIN_INT,
    b.VALUE_MIN_DEC,
    b.VALUE_MIN_STATE,
    b.VALUE_MIN_SOURCE,
    b.VALUE_MIN_INCLUSIVE,
    b.VALUE_MAX_INT,
    b.VALUE_MAX_DEC,
    b.VALUE_MAX_STATE,
    b.VALUE_MAX_SOURCE,
    b.VALUE_MAX_INCLUSIVE,
    b.LENGTH_MIN,
    b.LENGTH_MAX,
    b.LENGTH_STATE,
    b.LENGTH_SOURCE,
    b.SIZE_MIN,
    b.SIZE_MAX,
    b.SIZE_STATE,
    b.SIZE_SOURCE,
    b.DIGITS_INTEGER,
    b.DIGITS_FRACTION,
    b.DIGITS_STATE,
    b.DIGITS_SOURCE,
    b.HAS_GROUPS,
    b.GROUPS_VALUE,
    b.hasBoundary,
    b.hasUnresolved,

    n.NULL_RULE,
    n.NULL_RULE_SOURCE,
    n.BIND_REQUIRED,
    n.BIND_DEFAULT_VALUE,
    n.canBeNull,
    n.emptyExpectation
FROM r_arg a
LEFT JOIN v_type ty
    ON ty.filePath = a.filePath
   AND ty.typeName = a.className
LEFT JOIN v_bound b
    ON b.inputKind = 'parameter'
   AND b.filePath = a.filePath
   AND b.className = a.className
   AND b.process1 = a.process1
   AND b.argIndex = a.argIndex
LEFT JOIN v_conv c
    ON c.rootId = b.objectRootId
LEFT JOIN v_null_rule n
    ON n.inputKey = b.inputKey
;
