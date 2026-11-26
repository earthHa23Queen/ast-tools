-- ============================================================
-- no.199 v_oracle_observation（L4a 入力の確定）
--
-- テスト対象ごとに、使える観測対象（オラクルの観点の候補）を縦持ちで出す。
-- 「AI は SQL が示した候補から選ぶ」原則の、候補の元になる
-- （X/Y/Z の候補と同じ考え方）。
--
-- 候補の規則
--   メソッドの形から、あり得ないものだけを除く。
--   どれを使うかの判断（業務ロジック）は AI に委ねる。
--
--   戻り値の各種（return_value / return_field / return_path /
--   return_container / response / return_type_property）
--     … isConstructor = 0 で、returnType が 'void'・'-' 以外
--   インスタンス生成（instance_creation）
--     … isConstructor = 1、または returnType = '-'
--   依存先（dependency_invocation / dependency_argument）
--     … v_collaborator に依存先がある対象（差し込めない依存先は観測できない）
--   上記以外（例外・入力拒否・状態変化・入力の不変・実行どうしの関係、
--   および今後マスタに加わる観測対象）
--     … すべての対象
--
--   unit_test_use が 'USE' でない観測対象（結合テスト以降のもの、統合済みのもの）は除く。
--
-- 出力は「テスト対象1件 × 観測対象1件」。orderNo はマスタの n（並びに使う）。
--
-- 実装上の注意
--   v_collaborator は、依存先を持つ対象の一覧（coll）として1回だけ参照する。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_oracle_observation AS
WITH t AS (
    SELECT
        targetId,
        isConstructor,
        returnType
    FROM v_target
    WHERE isTarget = 1
),
coll AS (
    SELECT DISTINCT
        targetId
    FROM v_collaborator
)
SELECT
    t.targetId,
    o.vocab_id AS observationId,
    o.n        AS orderNo
FROM t
CROSS JOIN r_ovoc_observation o
LEFT JOIN coll c
    ON c.targetId = t.targetId
WHERE o.unit_test_use = 'USE'
  AND CASE
          WHEN o.vocab_id IN ('return_value', 'return_field', 'return_path',
                              'return_container', 'response', 'return_type_property')
              THEN t.isConstructor = 0 AND t.returnType NOT IN ('void', '-')
          WHEN o.vocab_id = 'instance_creation'
              THEN t.isConstructor = 1 OR t.returnType = '-'
          WHEN o.vocab_id IN ('dependency_invocation', 'dependency_argument')
              THEN c.targetId IS NOT NULL
          ELSE 1
      END
;
