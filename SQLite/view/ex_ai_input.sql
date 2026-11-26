-- ============================================================
-- no.127 ex_ai_input（L6 エクスポート）
--
-- テスト仕様生成 AI への入力。入力（引数・型ツリーのノード）1件を1行とし、
-- 対象・入力の情報に、X / Y / Z の候補リストを結合した形で出す。
-- AI は、各リストの中から観点を選び、組み合わせとケース番号（CaseNo）を決める。
-- 候補の直積は渡さない。
--
-- 行の単位
--   u_input の1行（inputKey）。候補が1件も無い入力、
--   および ex_target に無い対象の入力は出さない。
--
-- 候補リスト（区切りは ' / '。候補が無い軸は '-'）
--   xCandidateIds / xCandidateDetails / yCandidateIds / yCandidateDetails /
--   zCandidateIds / zCandidateDetails
--   書式は v_axis_list.sql を参照（y_basis・Y不要・シードなど）。
--
-- 結合の内容
--   ・対象   … ex_target の識別・組み立て方（creationKind など）
--   ・入力   … u_input のノード。境界値は '確定' のスロットだけを値にする（ex_input と同じ）
--
-- 含めないもの
--   role・import（ex_target の文脈情報）は、対象ごとに大きいため含めない。
--   AI へ渡すときは ex_target を別に渡し、targetId で対応づける。
--   依存先（ex_collaborator）・分岐（ex_branch）も同様に別扱い。
--
-- 実装上の注意
--   候補リストの連結は v_axis_list が行う。このビューは結合のみ。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_ai_input AS
SELECT
    t.targetId,
    t.className,
    t.methodName,
    t.visibility,
    t.creationKind,
    t.needsInstance,
    t.needsReflection,

    i.inputKey,
    i.inputKind,
    i.valueName || i.dataPath AS dataId,
    i.rawType,
    i.convModel,
    i.typeState,
    i.generationKind,
    i.isArray,
    i.isVarArgs,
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
    i.emptyExpectation,

    COALESCE(a.xIds, '-') AS xCandidateIds,
    COALESCE(a.xDetails, '-') AS xCandidateDetails,
    COALESCE(a.yIds, '-') AS yCandidateIds,
    COALESCE(a.yDetails, '-') AS yCandidateDetails,
    COALESCE(a.zIds, '-') AS zCandidateIds,
    COALESCE(a.zDetails, '-') AS zCandidateDetails
FROM v_axis_list a
JOIN u_input i
    ON i.inputKey = a.inputKey
JOIN ex_target t
    ON t.targetId = i.targetId
;
