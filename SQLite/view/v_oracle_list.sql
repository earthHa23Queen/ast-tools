-- ============================================================
-- no.200 v_oracle_list（L4a 入力の確定）
--
-- テスト対象ごとに、観測対象の候補を1行のリストへ連結する（AI 入力用）。
-- v_axis_list（X/Y/Z の候補リスト）と同じ役割。
--
-- 区切りは ai_input.csv の候補リストと同じ ' / '。
-- 並びはマスタの n の順（orderNo）。
--
-- ex_ai_oracle_input（ai_oracle_candidate.csv）が素通しする。
-- スナップショット（ex_oracle_candidate → snapo）と同じ v_oracle_observation から
-- 作るため、AI が見た候補と検証が使う候補は一致する。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_oracle_list AS
SELECT
    o.targetId,
    GROUP_CONCAT(o.observationId, ' / ') AS observationCandidateIds
FROM (
    SELECT
        targetId,
        observationId
    FROM v_oracle_observation
    ORDER BY targetId, orderNo
) o
GROUP BY o.targetId
;
