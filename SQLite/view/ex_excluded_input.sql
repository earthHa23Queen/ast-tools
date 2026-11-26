-- ============================================================
-- no.165 ex_excluded_input（L6 エクスポート）
--
-- ai_input.csv に載らない入力（型を確定できず、値を生成できない引数・型ツリーのノード）。
-- 出力: ai_input_excluded.csv
--
-- 目的
--   ai_input.csv は生成できる入力だけを持つため、
--   「引数を持つのに入力が無い対象」が、引数ゼロなのか、除外されたのかを区別できない。
--   除外された入力を、理由付きで残す。
--   後続のデータ生成ユーティリティが、この入力に何を渡すか（null・モック等）を
--   決めるための材料になる。
--
-- 列
--   targetId / className / methodName … 対象（ai_target.csv と同じ）
--   inputKey / inputKind             … ai_input.csv と同じ構成（parameter / tree）
--   dataId                           … ai_input.csv と同じ（valueName || dataPath）
--   rawType                          … 型の式
--   typeState                        … UNRESOLVED / PARSE_ERROR
--   unresolvedReason                 … r_obj_reason を参照
--
-- 注意
--   UNRESOLVED を推測で解決しない（v_conv の注意と同じ）。
--   ai_input.csv・ai_target.csv の列と行は変えない。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_excluded_input AS
SELECT
    t.targetId,
    t.className,
    t.methodName,

    i.inputKey,
    i.inputKind,
    i.valueName || i.dataPath AS dataId,
    i.rawType,
    i.typeState,
    COALESCE(r.unresolvedReason, '-') AS unresolvedReason
FROM u_input i
JOIN ex_target t
    ON t.targetId = i.targetId
LEFT JOIN r_obj_reason r
    ON r.rootId = i.rootId
   AND r.rawType = i.rawType
WHERE i.inputKind IN ('parameter', 'tree')
  AND i.isGeneratable = 0
;
