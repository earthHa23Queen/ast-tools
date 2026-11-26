-- ============================================================
-- no.132 ng_y（L5 検証）
--
-- テスト仕様書（spec）が、候補に無い Y 軸の観点（y_id）を使っているケースを検出する。
--
-- 照合先は snapc（エクスポート時点の候補のスナップショット）のうち axis = 'Y'。
-- 現在のデータから候補を再計算しない（AI が見た候補と検証が使う候補を一致させるため）。
--
-- 候補になる Y は、v_axis_y の全行（確定 / 既定値 / 未解決）。
-- 未解決の境界の Y は、機械では決められないため AI に委ねる候補として残る。

-- 観点ID_Y = '-'（Y を指定しないケース）は対象外。
-- 対象（targetId）ごとに照合するため、他の対象の候補にある y_id を
-- 使っている場合も検出される。
--
-- 出力は「ケース × 候補に無い y_id」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_y AS
SELECT
    s.CaseNo AS caseNo,
    s.観点ID_Y AS y_id
FROM spec_data s
LEFT JOIN snapc c
    ON c.targetId = s.targetId
   AND c.axis = 'Y'
   AND c.mirrorId = s.観点ID_Y
WHERE s.観点ID_Y <> '-'
  AND c.targetId IS NULL
;
