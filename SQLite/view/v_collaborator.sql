-- ============================================================
-- no.106 v_collaborator（L4a 入力の確定）
--
-- テスト対象ごとの依存先（コラボレータ）を確定する。
-- 依存先は、テスト時にモックへ差し替える対象となる。
--
-- 依存先の条件（すべてを満たすフィールド）
--   ・static でない          … r_field が static フィールドを除外している（定数は依存先ではない）
--   ・isFinal = 1           … コンストラクタで注入される想定のもの
--   ・typeState = 'PROJECT_TYPE' … 型が解析対象内にある
--   ・配列でない            … 単一の依存先のみ（コレクションは対象外）
--   ・型が enum / record でない … 値であり、モックの対象ではない
--
-- テスト対象の条件
--   ・isTarget = 1
--   ・isStatic = 0          … 静的メソッドはインスタンスのフィールドを使えない
--
--   コンストラクタは対象に含める。依存先はコンストラクタ経由で
--   注入するため、生成時に必要となる。
--
-- 出力は「テスト対象1件 × 依存先1件」。
-- 1つのクラスに複数のメソッドがあれば、同じ依存先が対象ごとに現れる。
--
-- 注意
--   フィールドのうち、実際にそのメソッドが使うものだけを絞る処理は
--   行わない（ASTからは使用有無を確定できないため、全件を返す）。
--   使用の判断は、後段（AI）が対象のコードを見て行う。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_collaborator AS
SELECT
    t.targetId,
    t.filePath,
    t.className,
    t.methodName,
    t.process1,
    f.valueName    AS fieldName,
    f.rawType      AS fieldType,
    f.typeFqn      AS refFqn,
    rt.typeKind    AS typeKind,
    rt.isInterface AS isInterface,
    f.inputKey     AS fieldInputKey
FROM v_target t
JOIN v_field f
    ON f.filePath = t.filePath
   AND f.className = t.className
JOIN v_type rt
    ON rt.fqn = f.typeFqn
   AND f.typeFqn <> '-'
WHERE t.isTarget = 1
  AND t.isStatic = 0
  AND f.isFinal = 1
  AND f.typeState = 'PROJECT_TYPE'
  AND f.isArray = 0
  AND rt.typeKind NOT IN ('ENUM', 'RECORD')
;
