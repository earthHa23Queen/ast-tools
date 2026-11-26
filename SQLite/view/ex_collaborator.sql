-- ============================================================
-- no.122 ex_collaborator（L6 エクスポート）
--
-- AI へ渡すモック対象（依存先）1件。
-- テスト対象（isTarget = 1）ごとの、単一の依存先（final × PROJECT_TYPE）。
-- v_collaborator が対象を絞り済み。
--
-- 使用有無は AST から確定できないため、全件を渡す。
-- 使うかどうかは AI が対象のコードから判断する。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_collaborator AS
SELECT
    targetId,
    fieldName,
    fieldType,
    refFqn,
    typeKind,
    isInterface
FROM v_collaborator
;
