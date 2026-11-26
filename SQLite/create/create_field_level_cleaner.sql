-- ============================================================
-- no.5 create_field_level_cleaner
--
-- Cleaner出力 field_level_cleaner.csv の本体テーブル。
-- フィールド（fieldKind='field'）と引数（fieldKind='parameter'）を保持する。
-- 引数は method_level の引数行の arg 列から作られているため、
-- process1 と argIndex を持つ（オーバーロードでも取り違えない）。
--
-- 境界値のスロット
--   値の範囲 : VALUE_MIN_INT / VALUE_MIN_DEC、VALUE_MAX_INT / VALUE_MAX_DEC
--              整数と小数は排他。使わない側は NULL。
--   長さ     : LENGTH_MIN / LENGTH_MAX
--   要素数   : SIZE_MIN / SIZE_MAX
--   桁数     : DIGITS_INTEGER / DIGITS_FRACTION
--
-- 状態列（*_STATE）
--   '-'     : 該当するアノテーションが無い
--   '確定'   : 値が確定している
--   '未解決' : 定数参照を解決できなかった、または式である
--   '対象外' : groups 付きのため、スロットに入れなかった
--
-- 境界値ケースの生成可否は、状態列が '確定' かどうかで判断する。
-- '未解決' の場合に lang_data_models の値で代替してはならない。
--
-- isStatic / accessModifier（末尾の2列）
--   ASTツールのフィールド行から引き継ぐ。static フィールド（定数など）は
--   テスト対象の入力ではないため、Cleaner が型の木を作らず（objectRootId = -1）、
--   r_field が除外する。引数（parameter）は isStatic = 0、accessModifier = '-'。
-- ============================================================

DROP TABLE IF EXISTS field_level_cleaner;

CREATE TABLE field_level_cleaner (
    n                    INTEGER NOT NULL,

    -- 位置
    filePath             TEXT    NOT NULL,
    className            TEXT    NOT NULL,
    methodName           TEXT    NOT NULL,  -- field の場合は '-'
    process1             INTEGER NOT NULL,  -- field の場合は -1
    argIndex             INTEGER NOT NULL,  -- field の場合は -1

    -- 値の定義
    fieldKind            TEXT    NOT NULL,  -- field / parameter
    fieldName            TEXT    NOT NULL,
    fieldType            TEXT    NOT NULL,  -- 型の式（生の表記）
    isFinal              INTEGER NOT NULL,  -- 0/1
    isVarArgs            INTEGER NOT NULL,  -- 0/1

    -- アノテーション
    rawAnnotations       TEXT    NOT NULL,
    annotationState      TEXT    NOT NULL,  -- 確定 / PARSE_ERROR

    -- 境界値：値の範囲（最小）
    VALUE_MIN_INT        INTEGER,           -- 小数の場合は NULL
    VALUE_MIN_DEC        TEXT,              -- 整数の場合は NULL
    VALUE_MIN_STATE      TEXT    NOT NULL,
    VALUE_MIN_SOURCE     TEXT    NOT NULL,  -- 由来のアノテーション名
    VALUE_MIN_INCLUSIVE  TEXT    NOT NULL,  -- 1/0/'-'

    -- 境界値：値の範囲（最大）
    VALUE_MAX_INT        INTEGER,
    VALUE_MAX_DEC        TEXT,
    VALUE_MAX_STATE      TEXT    NOT NULL,
    VALUE_MAX_SOURCE     TEXT    NOT NULL,
    VALUE_MAX_INCLUSIVE  TEXT    NOT NULL,

    -- 境界値：長さ
    LENGTH_MIN           INTEGER,
    LENGTH_MAX           INTEGER,
    LENGTH_STATE         TEXT    NOT NULL,
    LENGTH_SOURCE        TEXT    NOT NULL,

    -- 境界値：要素数
    SIZE_MIN             INTEGER,
    SIZE_MAX             INTEGER,
    SIZE_STATE           TEXT    NOT NULL,
    SIZE_SOURCE          TEXT    NOT NULL,

    -- 境界値：桁数
    DIGITS_INTEGER       INTEGER,
    DIGITS_FRACTION      INTEGER,
    DIGITS_STATE         TEXT    NOT NULL,
    DIGITS_SOURCE        TEXT    NOT NULL,

    -- null 可否
    NULL_RULE            TEXT    NOT NULL,  -- null禁止/空禁止/空白禁止/null可/'-'
    NULL_RULE_SOURCE     TEXT    NOT NULL,

    -- groups（適用範囲が限定された制約）
    HAS_GROUPS           INTEGER NOT NULL,  -- 0/1
    GROUPS_VALUE         TEXT    NOT NULL,  -- 複数は {A, B}

    -- バインディング情報
    BIND_REQUIRED        TEXT    NOT NULL,
    BIND_DEFAULT_VALUE   TEXT    NOT NULL,

    -- 型ツリーへのキー
    objectRootId         INTEGER NOT NULL,  -- object_level_cleaner.rootId。無い場合は -1

    -- 修飾子（ASTツールのフィールド行から引き継ぐ）
    isStatic             INTEGER NOT NULL,  -- 0/1。interface のフィールドは暗黙の static として 1
    accessModifier       TEXT    NOT NULL,  -- 修飾子をソースの記述どおり（例: private static final）。無ければ '-'

    PRIMARY KEY (n)
);
