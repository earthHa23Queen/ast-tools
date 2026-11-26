-- ============================================================
-- no.91 v_target（L4a 入力の確定）
--
-- テスト対象のメソッドを確定する。
--
-- 除外するもの
--   isAbstract        … 本体を持たない抽象メソッド
--   isDeclarationOnly … interface の宣言のみのメソッド
--   isImplicit        … 暗黙の正準コンストラクタ（ソースに存在しない合成行）
--   typeKind='UNKNOWN' … 型の種別を確定できなかったもの
--
-- 除外理由は excludeReason として残し、
-- 「なぜ対象にならなかったか」を後から追えるようにする。
-- isTarget = 1 の行のみが実際のテスト対象となる。
--
-- 除外しないもの（意図的）
--   private メソッド … リフレクションまたは間接テストで扱う。
--                      呼び出し方は v_harness が決める
--   抽象クラスの具象メソッド
--                    … インスタンス化の可否はASTから確定できない。
--                      実行時の失敗は F200 が事後的に分類する
--   record の正準コンストラクタ
--                    … 生成手段として必要
-- ============================================================

CREATE VIEW IF NOT EXISTS v_target AS
SELECT
    m.targetId,
    m.filePath,
    m.className,
    m.methodName,
    m.process1,
    m.fqn,
    m.typeKind,
    m.role,
    m.returnType,
    m.visibility,
    m.isConstructor,
    m.isStatic,
    m.isRecord,
    m.isEnum,
    m.isRecordConstructor,
    m.isInstantiable,

    CASE
        WHEN m.isAbstract = 1
          OR m.isDeclarationOnly = 1
          OR m.isImplicit = 1
          OR m.typeKind = 'UNKNOWN'
        THEN 0
        ELSE 1
    END AS isTarget,

    CASE
        WHEN m.isImplicit = 1        THEN '暗黙の正準コンストラクタ'
        WHEN m.isDeclarationOnly = 1 THEN 'interfaceの宣言のみ'
        WHEN m.isAbstract = 1        THEN '抽象メソッド'
        WHEN m.typeKind = 'UNKNOWN'  THEN '型の種別が不明'
        ELSE '-'
    END AS excludeReason
FROM v_method m
;
