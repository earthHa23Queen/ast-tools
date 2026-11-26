-- ============================================================
-- no.167 ex_container_no_child（L6 エクスポート）
--
-- Runtime では生成できないコンテナを、一覧にする。ng ではない。
-- 出力は「ケース × コンテナ（dataId）」。
--
-- 何を出すか
--   convModel が COLLECTION / SET / MAP のコンテナ行のうち、
--   Runtime が取りに行く子行（'[]' または '{key}' / '{value}'）が
--   ex_data_instruction に出力されていないもの。
--   子ノードが DTO、型が生成不能（未解決・型変数・ワイルドカードなど）、
--   または u_input に子ノード自体が無いため、もともと出力されない。
--   ng_data_instruction が検出する「出力されるはずの子行の欠落」とは別物。
--
-- 目的
--   このコンテナの値は、Runtime の getValue では組み立てられない。
--   JUnit 生成で AI が組み立てる範囲（決定論で書けない残余）を、
--   ケース単位で把握するための一覧。
--
-- 出す列
--   caseNo / dataId / targetId / convModel / referenceType
--   missingChild … 欠けている子の dataId（MAP は '{key}' と '{value}' を ' / ' で連結）
--   childState   … 子ノードの状態
--                  DTO        … 子ノードが DTO（DTO 自体は出力しない）
--                  生成不能   … 子ノードはあるが、isGeneratable = 0
--                  子ノードなし … u_input に子ノードが無い
--
-- 対象外
--   TARGET 行で mirrorY が array_length_null / array_length_empty のコンテナ
--   （Runtime はサイズが -1 / 0 のとき、子行を取りに行かない）。
--
-- 実装上の注意
--   ex_data_instruction と u_input は、CTE（d / c）で1回ずつだけ参照する。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_container_no_child AS
WITH d AS (
    SELECT
        caseNo,
        dataId,
        targetId,
        dataRole,
        convModel,
        referenceType,
        CASE
            WHEN INSTR(mirrorY, ':') > 0 THEN SUBSTR(mirrorY, INSTR(mirrorY, ':') + 1)
            ELSE mirrorY
        END AS yId
    FROM ex_data_instruction
),
c AS (
    SELECT
        targetId,
        valueName || dataPath AS dataId,
        MAX(CASE WHEN generationKind = 'DTO' THEN 1 ELSE 0 END) AS isDto,
        MAX(CASE WHEN isGeneratable = 1 THEN 1 ELSE 0 END) AS isGen
    FROM u_input
    WHERE inputKind IN ('parameter', 'tree')
    GROUP BY targetId, valueName || dataPath
),
need AS (
    SELECT caseNo, dataId, targetId, convModel, referenceType, dataId || '[]' AS childId
    FROM d
    WHERE UPPER(convModel) IN ('COLLECTION', 'SET')
      AND NOT (dataRole = 'TARGET' AND yId IN ('array_length_null', 'array_length_empty'))

    UNION ALL

    SELECT caseNo, dataId, targetId, convModel, referenceType, dataId || '{key}' AS childId
    FROM d
    WHERE UPPER(convModel) = 'MAP'
      AND NOT (dataRole = 'TARGET' AND yId IN ('array_length_null', 'array_length_empty'))

    UNION ALL

    SELECT caseNo, dataId, targetId, convModel, referenceType, dataId || '{value}' AS childId
    FROM d
    WHERE UPPER(convModel) = 'MAP'
      AND NOT (dataRole = 'TARGET' AND yId IN ('array_length_null', 'array_length_empty'))
),
miss AS (
    SELECT
        n.caseNo,
        n.dataId,
        n.targetId,
        n.convModel,
        n.referenceType,
        n.childId,
        CASE
            WHEN c.dataId IS NULL THEN '子ノードなし'
            WHEN c.isDto = 1 THEN 'DTO'
            ELSE '生成不能'
        END AS childState
    FROM need n
    LEFT JOIN c
        ON c.targetId = n.targetId
       AND c.dataId = n.childId
    WHERE NOT EXISTS (
        SELECT 1
        FROM d x
        WHERE x.caseNo = n.caseNo
          AND x.dataId = n.childId
    )
)
SELECT
    caseNo,
    dataId,
    targetId,
    convModel,
    referenceType,
    GROUP_CONCAT(childId, ' / ') AS missingChild,
    CASE
        WHEN SUM(CASE WHEN childState = 'DTO' THEN 1 ELSE 0 END) > 0 THEN 'DTO'
        WHEN SUM(CASE WHEN childState = '生成不能' THEN 1 ELSE 0 END) > 0 THEN '生成不能'
        ELSE '子ノードなし'
    END AS childState
FROM miss
GROUP BY caseNo, dataId, targetId, convModel, referenceType
;
