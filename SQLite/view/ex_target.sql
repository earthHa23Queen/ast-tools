-- ============================================================
-- no.119 ex_target（L6 エクスポート）
--
-- AI へ渡すテスト対象1件。isTarget = 1 のものだけを出す。
--
-- 内容
--   ・対象の識別と型      … targetId / fqn / typeKind / visibility など
--   ・組み立て方（決定論）… creationKind / needsInstance / needsReflection /
--                            ctorProcess1 / ctorArgCount / argCount
--   ・文脈                … role / importCount / imports
--
-- 列の並びと名前は外部仕様。変更するときは ex_ai_input と
-- エクスポートのシェルを同時に直すこと。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_target AS
SELECT
    t.targetId,
    t.filePath,
    t.className,
    t.methodName,
    t.process1,
    t.fqn,
    t.typeKind,
    t.visibility,
    t.returnType,
    t.isConstructor,
    t.isStatic,

    h.creationKind,
    h.needsInstance,
    h.needsReflection,
    h.ctorProcess1,
    h.ctorArgCount,
    h.argCount,

    c.role,
    c.importCount,
    c.imports
FROM v_target t
JOIN v_harness h
    ON h.targetId = t.targetId
LEFT JOIN v_method_context c
    ON c.targetId = t.targetId
WHERE t.isTarget = 1
;
