-- ============================================================
-- no.89 v_type（L4a 入力の確定）
--
-- 型マスタ。型1件につき1行。
--
-- r_type_def を基に、継承関係の件数と、テストの組み立てに
-- 関わる判定を付与する。
--
-- 付与する判定
--   isInstantiable   … インスタンス化できるか
--                      INTERFACE は不可。抽象クラスは、この時点では
--                      判別できないため CLASS として扱う
--                      （実行時の失敗は F200 が事後的に分類する）
--   isRecord         … record かどうか（正準コンストラクタで生成する）
--   isEnum           … enum かどうか（列挙子を値として使う）
--
-- typeKind = 'UNKNOWN' は、根拠が揃わなかった型。
-- メソッドを持たない interface などが該当し、テスト対象にはならない。
-- 推測で CLASS とはしない。
--
-- fqn は object_level_cleaner.typeFqn と等号で結合できる。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_type AS
SELECT
    t.filePath,
    t.typeName,
    t.packageName,
    t.outerTypeName,
    t.fqn,
    t.typeKind,
    t.constantCount,

    CASE WHEN t.outerTypeName <> '-' THEN 1 ELSE 0 END AS isNested,
    CASE WHEN t.typeKind = 'RECORD'    THEN 1 ELSE 0 END AS isRecord,
    CASE WHEN t.typeKind = 'ENUM'      THEN 1 ELSE 0 END AS isEnum,
    CASE WHEN t.typeKind = 'INTERFACE' THEN 1 ELSE 0 END AS isInterface,
    CASE WHEN t.typeKind IN ('CLASS', 'RECORD', 'ENUM') THEN 1 ELSE 0 END AS isInstantiable,

    (
        SELECT COUNT(*)
        FROM r_extends e
        WHERE e.fqn = t.fqn
    ) AS extendsCount,
    (
        SELECT COUNT(*)
        FROM r_implements i
        WHERE i.fqn = t.fqn
    ) AS implementsCount
FROM r_type_def t
;
