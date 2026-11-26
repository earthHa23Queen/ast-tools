-- ============================================================
-- no.131 ng_x（L5 検証）
--
-- テスト仕様書（spec）が、候補に無い X 軸の観点（x_id）を使っているケースを検出する。
--
-- 照合先は snapc（エクスポート時点の候補のスナップショット）のうち axis = 'X'。
-- X経路とZ経路のどちらから供給された x_id も、候補とみなす
-- （snapc には両経路の x_id が入っており、origin で区別できる）。
--
-- 観点ID_X = '-'（X を指定しないケース）は対象外。
-- 対象（targetId）ごとに照合するため、他の対象の候補にある x_id を
-- 使っている場合も検出される。
--
-- 出力は「ケース × 候補に無い x_id」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_x AS
SELECT
    s.CaseNo AS caseNo,
    s.観点ID_X AS x_id
FROM spec_data s
LEFT JOIN snapc c
    ON c.targetId = s.targetId
   AND c.axis = 'X'
   AND c.mirrorId = s.観点ID_X
WHERE s.観点ID_X <> '-'
  AND c.targetId IS NULL
;
