-- ============================================================
-- no.97 v_field（L4a 入力の確定）
--
-- クラス・record のフィールド1件の完成形。
-- v_arg と列の名前・並びを完全に揃えている（UNION ALL できる形）。
--
-- フィールドは引数ではないため、次の列は固定値になる。
--   targetId  … '-'
--   methodName … '-'
--   process1 / argIndex … -1
--   isVarArgs … 0
--
-- 結合の方針
--   土台     … r_field
--   境界値   … v_bound（inputKind = 'field'）
--              filePath + className + fieldName で結合
--   型       … v_conv を objectRootId で結合
--   null可否 … v_null_rule を inputKey で結合
--
-- inputKey
--   filePath # className # field # fieldName（v_bound と同じ構成）
--
-- 用途
--   ・v_type_tree_2 以降が、DTO の展開でフィールドを辿る際の入力
--   ・v_collaborator が、依存先（final × PROJECT_TYPE）を選ぶ入力
-- ============================================================

CREATE VIEW IF NOT EXISTS v_field AS
SELECT
    f.filePath || '#' || f.className || '#field#' || f.fieldName AS inputKey,
    'field' AS inputKind,
    '-' AS targetId,
    f.filePath,
    f.className,
    ty.fqn AS ownerFqn,
    '-' AS methodName,
    -1 AS process1,
    -1 AS argIndex,
    f.fieldName AS valueName,
    f.isFinal,
    0 AS isVarArgs,
    f.rawAnnotations AS annotationsRaw,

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
FROM r_field f
LEFT JOIN v_type ty
    ON ty.filePath = f.filePath
   AND ty.typeName = f.className
LEFT JOIN v_bound b
    ON b.inputKind = 'field'
   AND b.filePath = f.filePath
   AND b.className = f.className
   AND b.valueName = f.fieldName
LEFT JOIN v_conv c
    ON c.rootId = f.objectRootId
LEFT JOIN v_null_rule n
    ON n.inputKey = b.inputKey
;
