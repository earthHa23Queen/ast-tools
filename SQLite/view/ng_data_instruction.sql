-- ============================================================
-- no.168 ng_data_instruction（L5 検証）
--
-- JUnit Data Instruction（ex_data_instruction）が、Runtime で実行不能になる
-- 状態を検出する。出力は「ケース × dataId × 理由」。
--
-- 検出する理由
--   dataId重複
--     (caseNo, dataId) が2件以上ある。Runtime は同じキーを putIfAbsent で
--     読み込むため、1件でも重複すると CSV の読み込みで例外になり、
--     全ケースが実行不能になる。
--   子行欠落
--     コンテナ行（convModel が COLLECTION / SET / MAP）に対して、
--     Runtime が requireInstruction で取りに行く子行が出力されていない。
--       COLLECTION / SET … dataId + '[]'
--       MAP               … dataId + '{key}' と dataId + '{value}'
--     ただし、u_input の側で「生成可能な子ノード」が存在するのに、
--     ex_data_instruction に出ていないものだけを対象にする。
--     （ex_data_instruction の結合の欠陥、または出力条件の変更による回帰の検出）
--     子ノードが DTO・生成不能で、もともと出力されないものは、
--     ex_container_no_child が一覧にする。この検査の対象ではない。
--
-- 対象外
--   TARGET 行で mirrorY が array_length_null / array_length_empty のコンテナ。
--   Runtime は、サイズが -1（null）・0（空）のとき、子行を取りに行かない。
--   mirrorY は 'Y_xxx:array_length_null' の形のとき、':' より後ろで判定する。
--
-- 実装上の注意
--   ex_data_instruction は重いビューのため、先頭の CTE（d）で1回だけ参照する。
--   u_input も同様に、生成可能な子ノードの一覧（g）として1回だけ参照する。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_data_instruction AS
WITH d AS (
    SELECT
        caseNo,
        dataId,
        targetId,
        dataRole,
        convModel,
        CASE
            WHEN INSTR(mirrorY, ':') > 0 THEN SUBSTR(mirrorY, INSTR(mirrorY, ':') + 1)
            ELSE mirrorY
        END AS yId
    FROM ex_data_instruction
),
g AS (
    SELECT DISTINCT
        targetId,
        valueName || dataPath AS dataId
    FROM u_input
    WHERE inputKind IN ('parameter', 'tree')
      AND isGeneratable = 1
      AND generationKind <> 'DTO'
),
need AS (
    SELECT caseNo, dataId, targetId, dataId || '[]' AS childId
    FROM d
    WHERE UPPER(convModel) IN ('COLLECTION', 'SET')
      AND NOT (dataRole = 'TARGET' AND yId IN ('array_length_null', 'array_length_empty'))

    UNION ALL

    SELECT caseNo, dataId, targetId, dataId || '{key}' AS childId
    FROM d
    WHERE UPPER(convModel) = 'MAP'
      AND NOT (dataRole = 'TARGET' AND yId IN ('array_length_null', 'array_length_empty'))

    UNION ALL

    SELECT caseNo, dataId, targetId, dataId || '{value}' AS childId
    FROM d
    WHERE UPPER(convModel) = 'MAP'
      AND NOT (dataRole = 'TARGET' AND yId IN ('array_length_null', 'array_length_empty'))
)
SELECT
    d.caseNo AS caseNo,
    d.dataId AS dataId,
    'dataId重複' AS reason,
    '件数=' || COUNT(*) AS detail
FROM d
GROUP BY d.caseNo, d.dataId
HAVING COUNT(*) > 1

UNION ALL

SELECT
    n.caseNo AS caseNo,
    n.dataId AS dataId,
    '子行欠落' AS reason,
    '欠落=' || n.childId AS detail
FROM need n
JOIN g
    ON g.targetId = n.targetId
   AND g.dataId = n.childId
WHERE NOT EXISTS (
    SELECT 1
    FROM d x
    WHERE x.caseNo = n.caseNo
      AND x.dataId = n.childId
)
;
