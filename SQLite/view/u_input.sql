-- ============================================================
-- no.110 u_input（L3 ユニオン）
--
-- 入力値を1つにまとめる。次の3つの UNION ALL。
--   parameter … v_arg（メソッド・コンストラクタの引数）
--   field     … v_field（クラス・record のフィールド）
--   tree      … u_type_tree（DTOの展開・型引数・配列要素。深さ2以上）
--
-- 列は v_arg / v_field と同じ並びで、末尾に木の位置（path / depth / nodeKind / dataPath）を足す。
-- dataPath は Data Instruction の dataId の接尾辞（引数・フィールドは ''）。
-- parameter と field は path='$'/'-'、depth=1/0、nodeKind='ROOT'/'-' の固定値。
--
-- tree 行の扱い
--   ・深さ1（根）は引数そのもので v_arg と重複するため含めない。
--   ・inputKey は  <引数のinputKey>#tree#<path>  とする（全体で一意）。
--   ・引数側の位置情報（targetId など）は v_arg を inputKey で結合して補う。
--   ・valueName は、根の引数名（v_arg.valueName）にする。dataId（valueName || dataPath）が
--     「引数名 + 木の位置」（items[] / request.dbName）になるため。
--     ノード自身の名前は path から分かる（FIELD のフィールド名も path の末尾）。
--     以前は tree 行の valueName に FIELD 名 / '-' を入れており、dataId が
--     'arch.arch' や '-[]' になっていた。
--   ・nodeKind = 'FIELD' の行は、境界値・null可否を v_field から
--     fieldInputKey で結合して補う。FIELD 以外は境界値の列が NULL。
--   これらは列を揃えるための補完であり、値の加工は行わない。
--
-- 注意
--   境界値の *_STATE が '確定' のときだけ、境界値ケースを生成してよい
--   （hasBoundary = 1）。NULL（境界値の情報なし）は境界なしと同じ扱い。
-- ============================================================

CREATE VIEW IF NOT EXISTS u_input AS
SELECT
    a.inputKey AS inputKey,
    a.inputKind AS inputKind,
    a.targetId AS targetId,
    a.filePath AS filePath,
    a.className AS className,
    a.ownerFqn AS ownerFqn,
    a.methodName AS methodName,
    a.process1 AS process1,
    a.argIndex AS argIndex,
    a.valueName AS valueName,
    a.isFinal AS isFinal,
    a.isVarArgs AS isVarArgs,
    a.annotationsRaw AS annotationsRaw,
    a.rootId AS rootId,
    a.rawType AS rawType,
    a.baseType AS baseType,
    a.typeSimpleName AS typeSimpleName,
    a.typeFqn AS typeFqn,
    a.convModel AS convModel,
    a.typeState AS typeState,
    a.typeKind AS typeKind,
    a.generationKind AS generationKind,
    a.isGeneratable AS isGeneratable,
    a.isArray AS isArray,
    a.arrayDepth AS arrayDepth,
    a.VALUE_MIN_INT AS VALUE_MIN_INT,
    a.VALUE_MIN_DEC AS VALUE_MIN_DEC,
    a.VALUE_MIN_STATE AS VALUE_MIN_STATE,
    a.VALUE_MIN_SOURCE AS VALUE_MIN_SOURCE,
    a.VALUE_MIN_INCLUSIVE AS VALUE_MIN_INCLUSIVE,
    a.VALUE_MAX_INT AS VALUE_MAX_INT,
    a.VALUE_MAX_DEC AS VALUE_MAX_DEC,
    a.VALUE_MAX_STATE AS VALUE_MAX_STATE,
    a.VALUE_MAX_SOURCE AS VALUE_MAX_SOURCE,
    a.VALUE_MAX_INCLUSIVE AS VALUE_MAX_INCLUSIVE,
    a.LENGTH_MIN AS LENGTH_MIN,
    a.LENGTH_MAX AS LENGTH_MAX,
    a.LENGTH_STATE AS LENGTH_STATE,
    a.LENGTH_SOURCE AS LENGTH_SOURCE,
    a.SIZE_MIN AS SIZE_MIN,
    a.SIZE_MAX AS SIZE_MAX,
    a.SIZE_STATE AS SIZE_STATE,
    a.SIZE_SOURCE AS SIZE_SOURCE,
    a.DIGITS_INTEGER AS DIGITS_INTEGER,
    a.DIGITS_FRACTION AS DIGITS_FRACTION,
    a.DIGITS_STATE AS DIGITS_STATE,
    a.DIGITS_SOURCE AS DIGITS_SOURCE,
    a.HAS_GROUPS AS HAS_GROUPS,
    a.GROUPS_VALUE AS GROUPS_VALUE,
    a.hasBoundary AS hasBoundary,
    a.hasUnresolved AS hasUnresolved,
    a.NULL_RULE AS NULL_RULE,
    a.NULL_RULE_SOURCE AS NULL_RULE_SOURCE,
    a.BIND_REQUIRED AS BIND_REQUIRED,
    a.BIND_DEFAULT_VALUE AS BIND_DEFAULT_VALUE,
    a.canBeNull AS canBeNull,
    a.emptyExpectation AS emptyExpectation,
    '$' AS path,
    1 AS depth,
    'ROOT' AS nodeKind,
    '' AS dataPath
FROM v_arg a

UNION ALL

SELECT
    f.inputKey AS inputKey,
    f.inputKind AS inputKind,
    f.targetId AS targetId,
    f.filePath AS filePath,
    f.className AS className,
    f.ownerFqn AS ownerFqn,
    f.methodName AS methodName,
    f.process1 AS process1,
    f.argIndex AS argIndex,
    f.valueName AS valueName,
    f.isFinal AS isFinal,
    f.isVarArgs AS isVarArgs,
    f.annotationsRaw AS annotationsRaw,
    f.rootId AS rootId,
    f.rawType AS rawType,
    f.baseType AS baseType,
    f.typeSimpleName AS typeSimpleName,
    f.typeFqn AS typeFqn,
    f.convModel AS convModel,
    f.typeState AS typeState,
    f.typeKind AS typeKind,
    f.generationKind AS generationKind,
    f.isGeneratable AS isGeneratable,
    f.isArray AS isArray,
    f.arrayDepth AS arrayDepth,
    f.VALUE_MIN_INT AS VALUE_MIN_INT,
    f.VALUE_MIN_DEC AS VALUE_MIN_DEC,
    f.VALUE_MIN_STATE AS VALUE_MIN_STATE,
    f.VALUE_MIN_SOURCE AS VALUE_MIN_SOURCE,
    f.VALUE_MIN_INCLUSIVE AS VALUE_MIN_INCLUSIVE,
    f.VALUE_MAX_INT AS VALUE_MAX_INT,
    f.VALUE_MAX_DEC AS VALUE_MAX_DEC,
    f.VALUE_MAX_STATE AS VALUE_MAX_STATE,
    f.VALUE_MAX_SOURCE AS VALUE_MAX_SOURCE,
    f.VALUE_MAX_INCLUSIVE AS VALUE_MAX_INCLUSIVE,
    f.LENGTH_MIN AS LENGTH_MIN,
    f.LENGTH_MAX AS LENGTH_MAX,
    f.LENGTH_STATE AS LENGTH_STATE,
    f.LENGTH_SOURCE AS LENGTH_SOURCE,
    f.SIZE_MIN AS SIZE_MIN,
    f.SIZE_MAX AS SIZE_MAX,
    f.SIZE_STATE AS SIZE_STATE,
    f.SIZE_SOURCE AS SIZE_SOURCE,
    f.DIGITS_INTEGER AS DIGITS_INTEGER,
    f.DIGITS_FRACTION AS DIGITS_FRACTION,
    f.DIGITS_STATE AS DIGITS_STATE,
    f.DIGITS_SOURCE AS DIGITS_SOURCE,
    f.HAS_GROUPS AS HAS_GROUPS,
    f.GROUPS_VALUE AS GROUPS_VALUE,
    f.hasBoundary AS hasBoundary,
    f.hasUnresolved AS hasUnresolved,
    f.NULL_RULE AS NULL_RULE,
    f.NULL_RULE_SOURCE AS NULL_RULE_SOURCE,
    f.BIND_REQUIRED AS BIND_REQUIRED,
    f.BIND_DEFAULT_VALUE AS BIND_DEFAULT_VALUE,
    f.canBeNull AS canBeNull,
    f.emptyExpectation AS emptyExpectation,
    '-' AS path,
    0 AS depth,
    '-' AS nodeKind,
    '' AS dataPath
FROM v_field f

UNION ALL

SELECT
    t.inputKey || '#tree#' || t.path AS inputKey,
    'tree' AS inputKind,
    a.targetId AS targetId,
    a.filePath AS filePath,
    a.className AS className,
    a.ownerFqn AS ownerFqn,
    a.methodName AS methodName,
    a.process1 AS process1,
    a.argIndex AS argIndex,
    a.valueName AS valueName,
    COALESCE(f.isFinal, 0) AS isFinal,
    0 AS isVarArgs,
    COALESCE(f.annotationsRaw, '-') AS annotationsRaw,
    t.rootId AS rootId,
    t.rawType AS rawType,
    t.baseType AS baseType,
    t.typeSimpleName AS typeSimpleName,
    t.typeFqn AS typeFqn,
    t.convModel AS convModel,
    t.typeState AS typeState,
    t.typeKind AS typeKind,
    t.generationKind AS generationKind,
    t.isGeneratable AS isGeneratable,
    t.isArray AS isArray,
    t.arrayDepth AS arrayDepth,
    f.VALUE_MIN_INT AS VALUE_MIN_INT,
    f.VALUE_MIN_DEC AS VALUE_MIN_DEC,
    f.VALUE_MIN_STATE AS VALUE_MIN_STATE,
    f.VALUE_MIN_SOURCE AS VALUE_MIN_SOURCE,
    f.VALUE_MIN_INCLUSIVE AS VALUE_MIN_INCLUSIVE,
    f.VALUE_MAX_INT AS VALUE_MAX_INT,
    f.VALUE_MAX_DEC AS VALUE_MAX_DEC,
    f.VALUE_MAX_STATE AS VALUE_MAX_STATE,
    f.VALUE_MAX_SOURCE AS VALUE_MAX_SOURCE,
    f.VALUE_MAX_INCLUSIVE AS VALUE_MAX_INCLUSIVE,
    f.LENGTH_MIN AS LENGTH_MIN,
    f.LENGTH_MAX AS LENGTH_MAX,
    f.LENGTH_STATE AS LENGTH_STATE,
    f.LENGTH_SOURCE AS LENGTH_SOURCE,
    f.SIZE_MIN AS SIZE_MIN,
    f.SIZE_MAX AS SIZE_MAX,
    f.SIZE_STATE AS SIZE_STATE,
    f.SIZE_SOURCE AS SIZE_SOURCE,
    f.DIGITS_INTEGER AS DIGITS_INTEGER,
    f.DIGITS_FRACTION AS DIGITS_FRACTION,
    f.DIGITS_STATE AS DIGITS_STATE,
    f.DIGITS_SOURCE AS DIGITS_SOURCE,
    f.HAS_GROUPS AS HAS_GROUPS,
    f.GROUPS_VALUE AS GROUPS_VALUE,
    f.hasBoundary AS hasBoundary,
    f.hasUnresolved AS hasUnresolved,
    f.NULL_RULE AS NULL_RULE,
    f.NULL_RULE_SOURCE AS NULL_RULE_SOURCE,
    f.BIND_REQUIRED AS BIND_REQUIRED,
    f.BIND_DEFAULT_VALUE AS BIND_DEFAULT_VALUE,
    f.canBeNull AS canBeNull,
    f.emptyExpectation AS emptyExpectation,
    t.path AS path,
    t.depth AS depth,
    t.nodeKind AS nodeKind,
    t.dataPath AS dataPath
FROM u_type_tree t
JOIN v_arg a
    ON a.inputKey = t.inputKey
LEFT JOIN v_field f
    ON f.inputKey = t.fieldInputKey
   AND t.fieldInputKey <> '-'
WHERE t.depth >= 2
;
