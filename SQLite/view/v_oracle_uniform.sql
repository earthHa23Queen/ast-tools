-- ============================================================
-- no.219 v_oracle_uniform（L4a 入力の確定）
--
-- 同じ対象（targetId）で、入力条件の違いが結果に現れやすい組のケースどうしが、
-- オラクルの3列（Observation・Expected）まで同じになっているものを出す。
-- 仕様書生成のプロンプト 9.11 の「必ず比べる組」にあたる。
--
-- 組（pairKind）
--   NULL_EMPTY-NORMAL … null・空（Y が _null で終わる、length_empty・array_length_empty、Z = null・empty）と、
--                        通常の値（Y が _normal_mid で終わる）
--   INSIDE-OUTSIDE    … 境界の内側（Y が _min・_max で終わる）と、外側（_min_minus_1・_max_plus_1 で終わる）
--
-- ng ではない。根拠を確かめた結果として同じ判定になる、正当な場合もあるため。
-- 件数が多いときは、判断を省いた（入力条件を確かめずに同じ判定を割り当てた）疑いが強い。
--
-- 3列は、取込時に確定値で UPDATE した後の spec_data のもの。
-- CSV の行を1行に保つため、3列の改行は ' / ' に置き換えて出す。
-- 出力は「組 × 対象 × 判定の形」。caseNoA・caseNoB は、その形を持つ両側のケースの代表（最小の CaseNo）。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_oracle_uniform AS
WITH c AS (
    SELECT
        CaseNo,
        targetId,
        Observation,
        Expected,
        CASE
            WHEN 観点ID_Y LIKE '%\_null' ESCAPE '\'
              OR 観点ID_Y IN ('length_empty', 'array_length_empty')
              OR 観点ID_Z IN ('null', 'empty')
                THEN 'NULL_EMPTY'
            WHEN 観点ID_Y LIKE '%\_normal\_mid' ESCAPE '\'
                THEN 'NORMAL'
            WHEN 観点ID_Y LIKE '%\_min\_minus\_1' ESCAPE '\'
              OR 観点ID_Y LIKE '%\_max\_plus\_1' ESCAPE '\'
                THEN 'OUTSIDE'
            WHEN 観点ID_Y LIKE '%\_min' ESCAPE '\'
              OR 観点ID_Y LIKE '%\_max' ESCAPE '\'
                THEN 'INSIDE'
        END AS side
    FROM spec_data
),
p (pairKind, sideA, sideB) AS (
    VALUES
        ('NULL_EMPTY-NORMAL', 'NULL_EMPTY', 'NORMAL'),
        ('INSIDE-OUTSIDE',    'INSIDE',     'OUTSIDE')
)
SELECT
    p.pairKind,
    a.targetId,
    MIN(a.CaseNo)              AS caseNoA,
    MIN(b.CaseNo)              AS caseNoB,
    COUNT(DISTINCT a.CaseNo)   AS countA,
    COUNT(DISTINCT b.CaseNo)   AS countB,
    REPLACE(a.Observation, char(10), ' / ') AS Observation,
    REPLACE(a.Expected, char(10), ' / ')    AS Expected
FROM p
JOIN c a
    ON a.side = p.sideA
JOIN c b
    ON b.side = p.sideB
   AND b.targetId = a.targetId
   AND b.Observation = a.Observation
   AND b.Expected = a.Expected
GROUP BY
    p.pairKind,
    a.targetId,
    a.Observation,
    a.Expected
;
