-- ============================================================
-- no.133 ng_z（L5 検証）
--
-- テスト仕様書（spec）が、候補に無い Z 軸の観点（z_id）を使っているケースを検出する。
--
-- 照合先は snapc（エクスポート時点の候補のスナップショット）のうち axis = 'Z'。
-- 現在のデータから候補を再計算しない（AI が見た候補と検証が使う候補を一致させるため）。
--
-- 観点ID_Z = '-'（Z を指定しないケース）は対象外。
-- 対象（targetId）ごとに照合するため、他の対象の候補にある z_id を
-- 使っている場合も検出される。
--
-- 出力は「ケース × 候補に無い z_id」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_z AS
SELECT
    s.CaseNo AS caseNo,
    s.観点ID_Z AS z_id
FROM spec_data s
LEFT JOIN snapc c
    ON c.targetId = s.targetId
   AND c.axis = 'Z'
   AND c.mirrorId = s.観点ID_Z
WHERE s.観点ID_Z <> '-'
  AND c.targetId IS NULL
;
