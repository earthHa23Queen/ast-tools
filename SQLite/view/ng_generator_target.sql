-- ============================================================
-- no.138 ng_generator_target（L5 検証）
--
-- Data Generator が値を生成する対象が、正しく定まらないケースを検出する。
-- 出力は「ケース × 理由」。
--
-- 検出する理由
--   generatorTarget不一致
--     generatorTarget ≠ targetId（プロンプト §23：完全一致が必須）。
--   TARGET指示なし
--     ex_data_instruction に、そのケースの dataRole = 'TARGET' の行が無い。
--     観点ID（X / Y / Z）が、同じ入力の候補（スナップショット snapi）に
--     すべては含まれないため、生成対象を特定できない（v_case_target が対象の入力を返さない）。
--     例: 引数 A 用の Y と、引数 B 用の X を1つのケースに混ぜている場合。
--     X / Y / Z がすべて '-'（通常値のケース）は対象外。
--
-- 実装上の注意
--   ex_data_instruction は TARGET の有無を見る1回だけの参照にする。
--   TARGET の判定はスナップショットを使うため、現在の候補は再計算しない。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_generator_target AS
SELECT
    s.CaseNo AS caseNo,
    'generatorTarget不一致' AS reason
FROM spec_data s
WHERE COALESCE(s.generatorTarget, '') <> COALESCE(s.targetId, '')

UNION ALL

SELECT
    s.CaseNo,
    'TARGET指示なし'
FROM spec_data s
LEFT JOIN (
    SELECT DISTINCT caseNo
    FROM ex_data_instruction
    WHERE dataRole = 'TARGET'
) d
    ON d.caseNo = s.CaseNo
WHERE d.caseNo IS NULL
  AND NOT (s.観点ID_X = '-' AND s.観点ID_Y = '-' AND s.観点ID_Z = '-')
;
