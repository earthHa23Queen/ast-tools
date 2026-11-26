-- ============================================================
-- no.163 v_case_target（L4a 入力の確定）
--
-- テスト仕様書（spec）の各ケースが、どの入力（inputKey）を対象とするかを返す。
-- 照合先は snapi（エクスポート時点の候補のスナップショット）。
-- 現在のデータから候補を再計算しない（AI が見た候補と、判定に使う候補を一致させるため）。
--
-- 対象となる入力
--   ケースの観点ID（X / Y / Z のうち '-' でないもの）が、
--   すべて、その入力の候補に含まれる入力。
--   一致した軸の数が、ケースで指定された軸の数と等しいかで判定する。
--   X / Y / Z がすべて '-'（通常値のケース）は、対象の入力を持たない。
--   複数の入力が一致する場合は、すべて返す。
--
-- 出力
--   caseNo   … spec の CaseNo
--   inputKey … 対象の入力
--   y_basis / y_min / y_max … 一致した Y 候補の根拠と既定の境界値（Y を指定しないケースは NULL）
--
-- 参照は spec_data（L1。CaseNo を連結した spec を投入した表）と snapi（L1）のみ。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_case_target AS
SELECT
    s.CaseNo AS caseNo,
    m.inputKey,
    MAX(CASE WHEN m.axis = 'Y' THEN m.y_basis END) AS y_basis,
    MAX(CASE WHEN m.axis = 'Y' THEN m.y_min END) AS y_min,
    MAX(CASE WHEN m.axis = 'Y' THEN m.y_max END) AS y_max
FROM spec_data s
JOIN snapi m
    ON m.targetId = s.targetId
   AND (   (m.axis = 'X' AND m.mirrorId = s.観点ID_X)
        OR (m.axis = 'Y' AND m.mirrorId = s.観点ID_Y)
        OR (m.axis = 'Z' AND m.mirrorId = s.観点ID_Z))
GROUP BY s.CaseNo, m.inputKey
HAVING COUNT(DISTINCT m.axis) =
       MAX((s.観点ID_X <> '-') + (s.観点ID_Y <> '-') + (s.観点ID_Z <> '-'))
;
