-- ============================================================
-- no.130 ng_target（L5 検証）
--
-- テスト仕様書（spec）が、存在しないテスト対象を参照しているケースを検出する。
--
-- 照合先は snapt（エクスポート時点のテスト対象のスナップショット）。
-- 現在のデータから対象を再計算しない。
--   ・AI が見た対象と、検証が使う対象が必ず一致する
--   ・カタログや設定を途中で変えても、検証結果がぶれない
--
-- 出力は「ケース × 存在しない targetId」。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_target AS
SELECT
    s.CaseNo AS caseNo,
    s.targetId
FROM spec_data s
LEFT JOIN snapt t
    ON t.targetId = s.targetId
WHERE t.targetId IS NULL
;
