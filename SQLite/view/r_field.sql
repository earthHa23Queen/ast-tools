-- ============================================================
-- no.75 r_field（L2 特殊行の抽出）
--
-- クラス・record のフィールドを抽出する（fieldKind = 'field'）。
-- static フィールド（isStatic = 1）は含めない。
--   定数など、クラスに固定された値であり、テスト対象の入力でも依存先でもないため。
--   これを含めると、DTO の展開（型ツリー）と依存先に、定数が大量に入り込む。
--   （Cleaner は static フィールドの型の木を作らない。ここでの除外は、
--    v_field と v_collaborator を含む、フィールドを使うすべてのビューに効く）
--
-- 用途
--   ・DTOのフィールドとして、型ツリーの展開に使う
--   ・依存先（コラボレータ）の抽出に使う
--     条件: isFinal = 1 かつ、型が解析対象内（objectRootId 経由で
--           olc の typeState = 'PROJECT_TYPE' を確認する）
--
-- record の構成要素も、暗黙的に final なフィールドとしてここに含まれる。
--
-- 境界値のスロットは、整数と小数が排他で、使わない側は NULL。
-- *_STATE が '確定' のときだけ、境界値ケースを生成してよい。
-- '未解決' の場合に lang_data_models の値で代替してはならない。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_field AS
SELECT
    filePath,
    className,
    fieldName,
    fieldType,
    isFinal,
    rawAnnotations,
    annotationState,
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
    NULL_RULE,
    NULL_RULE_SOURCE,
    HAS_GROUPS,
    GROUPS_VALUE,
    BIND_REQUIRED,
    BIND_DEFAULT_VALUE,
    objectRootId
FROM flc
WHERE fieldKind = 'field'
  AND isStatic = 0
;
