-- ============================================================
-- no.206 ex_ai_oracle_input（L6 エクスポート）
--
-- テスト仕様生成AIへの、観測対象の候補（対象1件 = 1行）。v_oracle_list を素通しする。
-- 出力: ai_oracle_candidate.csv（exportAiInput.sh）
--
-- observationCandidateIds は、観測対象の ID を ' / ' でつないだもの（マスタの n の順）。
-- AI は、テスト仕様書の Observation の列に、この候補の ID だけを書く
-- （候補に無い観測対象は ng_oracle_candidate が検出する）。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_ai_oracle_input AS
SELECT
    targetId,
    observationCandidateIds
FROM v_oracle_list
;
