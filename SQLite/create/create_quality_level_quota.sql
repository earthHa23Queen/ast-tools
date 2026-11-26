-- ============================================================
-- no.21 create_quality_level_quota
--
-- 品質要求水準ごとの、X の採用本数。
--
-- 単位は「水準 × conv_model × quality_id」。同じ quality_id の要素を、
-- x_axis_rank の rank の小さい順に quota 個まで採用する。
--   quota = -1 … その観点の要素をすべて採用
--   行なし     … 枠なし（すべて採用）として扱う
--
-- 言語は持たない。水準は数値が小さいほど厳格で、
-- 水準が大きくなるほど quota は増えない（非増加）ようにする。
-- ============================================================

CREATE TABLE IF NOT EXISTS quality_level_quota (
    n              INTEGER PRIMARY KEY,
    quality_level  INTEGER,  -- 1〜9
    conv_model     TEXT,     -- STRING / CHAR / NUMBER / DECIMAL / DATE / DATETIME / FILE
    quality_id     INTEGER,  -- 品質観点優先順位表の分類（1〜15）
    quota          INTEGER,  -- 採用する要素の本数。-1 は全件
    memo           TEXT
);
