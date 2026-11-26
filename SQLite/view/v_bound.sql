-- ============================================================
-- no.94 v_bound（L4a 入力の確定）
--
-- 引数・フィールドの境界値と、その状態・出所をまとめる。
--
-- inputKey
--   値1件の一意識別子。種別によって構成が異なる。
--     引数     : targetId # arg # argIndex
--     フィールド: filePath # className # field # fieldName
--                （filePath を含める。Builder のように同名のネストクラスが
--                  複数のファイルにあると、className だけでは衝突し、
--                  v_null_rule との結合で行が増える）
--   列は1つで、値の作り方だけが種別ごとに違う。
--
-- 状態列（*_STATE）
--   '-'     … 該当するアノテーションが無い
--   '確定'   … 値が確定している
--   '未解決' … 定数参照を解決できなかった、または式である
--   '対象外' … groups 付きのため、スロットに入れなかった
--
-- 重要
--   '未解決' の場合に lang_data_models の値で代替してはならない。
--   代替すると、架空の境界でテストが作られ、しかもその誤りは
--   PIT にもカバレッジにも現れない（境界の判定は
--   バリデーションフレームワークの中にあるため）。
--   境界値ケースの生成可否は hasBoundary で判断する。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_bound AS
SELECT
    filePath || '#' || className || '#' || process1 || '#arg#' || argIndex AS inputKey,
    'parameter' AS inputKind,
    filePath,
    className,
    methodName,
    process1,
    argIndex,
    argName AS valueName,

    VALUE_MIN_INT,
    VALUE_MIN_DEC,
    VALUE_MIN_STATE,
    VALUE_MIN_SOURCE,
    VALUE_MIN_INCLUSIVE,
    VALUE_MAX_INT,
    VALUE_MAX_DEC,
    VALUE_MAX_STATE,
    VALUE_MAX_SOURCE,
    VALUE_MAX_INCLUSIVE,
    LENGTH_MIN,
    LENGTH_MAX,
    LENGTH_STATE,
    LENGTH_SOURCE,
    SIZE_MIN,
    SIZE_MAX,
    SIZE_STATE,
    SIZE_SOURCE,
    DIGITS_INTEGER,
    DIGITS_FRACTION,
    DIGITS_STATE,
    DIGITS_SOURCE,
    HAS_GROUPS,
    GROUPS_VALUE,
    objectRootId,

    CASE
        WHEN VALUE_MIN_STATE = '確定'
          OR VALUE_MAX_STATE = '確定'
          OR LENGTH_STATE = '確定'
          OR SIZE_STATE = '確定'
          OR DIGITS_STATE = '確定'
        THEN 1 ELSE 0
    END AS hasBoundary,

    CASE
        WHEN VALUE_MIN_STATE = '未解決'
          OR VALUE_MAX_STATE = '未解決'
          OR LENGTH_STATE = '未解決'
          OR SIZE_STATE = '未解決'
          OR DIGITS_STATE = '未解決'
        THEN 1 ELSE 0
    END AS hasUnresolved
FROM r_param

UNION ALL

SELECT
    filePath || '#' || className || '#field#' || fieldName AS inputKey,
    'field' AS inputKind,
    filePath,
    className,
    '-' AS methodName,
    -1 AS process1,
    -1 AS argIndex,
    fieldName AS valueName,

    VALUE_MIN_INT,
    VALUE_MIN_DEC,
    VALUE_MIN_STATE,
    VALUE_MIN_SOURCE,
    VALUE_MIN_INCLUSIVE,
    VALUE_MAX_INT,
    VALUE_MAX_DEC,
    VALUE_MAX_STATE,
    VALUE_MAX_SOURCE,
    VALUE_MAX_INCLUSIVE,
    LENGTH_MIN,
    LENGTH_MAX,
    LENGTH_STATE,
    LENGTH_SOURCE,
    SIZE_MIN,
    SIZE_MAX,
    SIZE_STATE,
    SIZE_SOURCE,
    DIGITS_INTEGER,
    DIGITS_FRACTION,
    DIGITS_STATE,
    DIGITS_SOURCE,
    HAS_GROUPS,
    GROUPS_VALUE,
    objectRootId,

    CASE
        WHEN VALUE_MIN_STATE = '確定'
          OR VALUE_MAX_STATE = '確定'
          OR LENGTH_STATE = '確定'
          OR SIZE_STATE = '確定'
          OR DIGITS_STATE = '確定'
        THEN 1 ELSE 0
    END AS hasBoundary,

    CASE
        WHEN VALUE_MIN_STATE = '未解決'
          OR VALUE_MAX_STATE = '未解決'
          OR LENGTH_STATE = '未解決'
          OR SIZE_STATE = '未解決'
          OR DIGITS_STATE = '未解決'
        THEN 1 ELSE 0
    END AS hasUnresolved
FROM r_field
;
