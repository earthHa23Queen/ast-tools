-- ============================================================
-- no.90 v_method（L4a 入力の確定）
--
-- メソッド一覧に、型の種別とテスト対象の判定材料を付与する。
--
-- targetId
--   テスト対象の一意識別子。テスト仕様書・Data Generator・
--   テストデータ・テストコードを接続する契約キーとなる。
--   構成: filePath # className # process1
--   （methodName はオーバーロードで重複するため使わない）
--
-- 付与する判定
--   isConstructor   … methodName が 'Constructor{n}'
--   isStatic        … インスタンス化が不要
--   isAbstract      … 本体を持たない（テスト対象外）
--   isImplicit      … ソースに存在しない合成行（テスト対象外）
--   isDeclarationOnly … interface の宣言のみのメソッド（テスト対象外）
--   visibility      … PUBLIC / PROTECTED / PACKAGE / PRIVATE
--
-- visibility の解決
--   accessModifier の '-' は、通常のクラスではパッケージプライベート、
--   interface では暗黙の public を意味する。
--   型の種別と組み合わせてここで解決する。
--
-- 除外そのものは v_target が行う。このビューは判定材料までを揃える。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_method AS
SELECT
    m.filePath || '#' || m.className || '#' || m.process1 AS targetId,

    m.filePath,
    m.className,
    m.methodName,
    m.process1,
    m.role,
    m.returnType,

    t.fqn,
    t.typeKind,
    t.isInstantiable,
    t.isRecord,
    t.isEnum,
    t.isInterface,

    CASE WHEN m.methodName LIKE 'Constructor%' THEN 1 ELSE 0 END AS isConstructor,
    CASE WHEN m.mtStatic   = '静的'   THEN 1 ELSE 0 END AS isStatic,
    CASE WHEN m.mtAbstract = '抽象'   THEN 1 ELSE 0 END AS isAbstract,
    CASE WHEN m.mtImplicit = '暗黙'   THEN 1 ELSE 0 END AS isImplicit,
    CASE WHEN m.mtRecord   = 'record' THEN 1 ELSE 0 END AS isRecordConstructor,
    CASE WHEN m.mtSynchronized = 'synchronized' THEN 1 ELSE 0 END AS isSynchronized,
    CASE WHEN m.amDefault  = 'default' THEN 1 ELSE 0 END AS isDefaultMethod,

    -- interface の宣言のみのメソッド（本体を持たない）
    CASE
        WHEN t.typeKind = 'INTERFACE'
         AND m.mtAbstract = '抽象'
         AND m.amDefault = '-'
        THEN 1
        ELSE 0
    END AS isDeclarationOnly,

    -- 公開範囲の解決
    CASE
        WHEN m.amVisibility <> '-'        THEN UPPER(m.amVisibility)
        WHEN t.typeKind = 'INTERFACE'     THEN 'PUBLIC'
        WHEN t.typeKind = 'UNKNOWN'       THEN 'UNKNOWN'
        ELSE 'PACKAGE'
    END AS visibility
FROM r_method m
LEFT JOIN v_type t
    ON t.filePath = m.filePath
   AND t.typeName = m.className
;
