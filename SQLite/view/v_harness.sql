-- ============================================================
-- no.92 v_harness（L4a 入力の確定）
--
-- テストコードの組み立て方を決定論的に確定する。
-- これまでAIが推測していた部分を、ソースの事実から定める。
--
-- 確定する内容
--   needsInstance     … インスタンス化が必要か（static なら不要）
--   needsReflection   … 直接呼べないか（private なら必要）
--   creationKind      … 生成手段
--                        STATIC      : 生成不要
--                        RECORD      : 正準コンストラクタで生成
--                        ENUM        : 列挙子を使う
--                        CONSTRUCTOR : コンストラクタで生成
--                        UNKNOWN     : 判断できない
--   ctorProcess1      … 生成に使うコンストラクタの process1
--                        （引数が最も少ないものを既定とする）
--   ctorArgCount      … そのコンストラクタの引数の数
--   argCount          … 対象メソッド自身の引数の数
--
-- コンストラクタの選択
--   複数ある場合は、引数が最も少ないものを既定とする。
--   引数0個のコンストラクタがあれば、それが選ばれる。
--   実際にどれを使うかはAIが判断してよいが、既定値は決めておく。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_harness AS
SELECT
    t.targetId,
    t.filePath,
    t.className,
    t.methodName,
    t.process1,
    t.fqn,

    CASE
        WHEN t.isStatic = 1      THEN 0
        WHEN t.isConstructor = 1 THEN 0
        ELSE 1
    END AS needsInstance,

    CASE WHEN t.visibility = 'PRIVATE' THEN 1 ELSE 0 END AS needsReflection,

    CASE
        WHEN t.isStatic = 1 OR t.isConstructor = 1 THEN 'STATIC'
        WHEN t.isRecord = 1                        THEN 'RECORD'
        WHEN t.isEnum = 1                          THEN 'ENUM'
        WHEN t.isInstantiable = 1                  THEN 'CONSTRUCTOR'
        ELSE 'UNKNOWN'
    END AS creationKind,

    -- 生成に使うコンストラクタ（引数が最も少ないもの）
    (
        SELECT c.process1
        FROM v_method c
        WHERE c.filePath = t.filePath
          AND c.className = t.className
          AND c.isConstructor = 1
          AND c.isImplicit = 0
        ORDER BY
            (SELECT COUNT(*)
             FROM r_arg a
             WHERE a.filePath = c.filePath
               AND a.className = c.className
               AND a.process1 = c.process1),
            c.process1
        LIMIT 1
    ) AS ctorProcess1,

    (
        SELECT COUNT(*)
        FROM r_arg a
        WHERE a.filePath = t.filePath
          AND a.className = t.className
          AND a.process1 = (
                SELECT c.process1
                FROM v_method c
                WHERE c.filePath = t.filePath
                  AND c.className = t.className
                  AND c.isConstructor = 1
                  AND c.isImplicit = 0
                ORDER BY
                    (SELECT COUNT(*)
                     FROM r_arg a2
                     WHERE a2.filePath = c.filePath
                       AND a2.className = c.className
                       AND a2.process1 = c.process1),
                    c.process1
                LIMIT 1
            )
    ) AS ctorArgCount,

    (
        SELECT COUNT(*)
        FROM r_arg a
        WHERE a.filePath = t.filePath
          AND a.className = t.className
          AND a.process1 = t.process1
    ) AS argCount
FROM v_target t
WHERE t.isTarget = 1
;
