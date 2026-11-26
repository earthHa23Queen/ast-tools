-- ============================================================
-- no.134 ng_case_duplicate（L5 検証）
--
-- テスト仕様書（spec）に、同一条件のケースが複数ある場合を検出する。
--
-- 同一条件の定義
--   targetId・観点ID_X・観点ID_Y・観点ID_Z がすべて一致する。
--   CaseNo が異なっても、条件が同じなら重複とみなす。
--
-- 出力は「重複しているケース × 同じ条件のケース数」。
-- 重複している全ケースが並ぶ（どれを残すかは判断しない）。
--
-- 実装上の注意
--   spec_data は1回だけ参照し、ウィンドウ関数で件数を数える。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_case_duplicate AS
SELECT
    d.CaseNo AS caseNo,
    d.targetId,
    d.観点ID_X AS x_id,
    d.観点ID_Y AS y_id,
    d.観点ID_Z AS z_id,
    d.duplicateCount
FROM (
    SELECT
        s.CaseNo,
        s.targetId,
        s.観点ID_X,
        s.観点ID_Y,
        s.観点ID_Z,
        COUNT(*) OVER (
            PARTITION BY s.targetId, s.観点ID_X, s.観点ID_Y, s.観点ID_Z
        ) AS duplicateCount
    FROM spec_data s
) d
WHERE d.duplicateCount > 1
;
