-- ============================================================
-- no.7 create_type_level_cleaner
--
-- Cleaner出力 type_level_cleaner.csv の本体テーブル。
-- 型1件につき、継承関係（extends / implements）ごとに1行を持つ。
-- 継承関係が無い型は、refKind='-' の1行だけが存在する。
--
-- そのため、型1件1行として扱う場合は DISTINCT による重複排除が必要
-- （r_type_def ビューが担当する）。
--
-- typeKind は既存の行から導出したもの。根拠が揃わない場合は UNKNOWN。
-- 推測で CLASS とはしない。
--
-- 結合キー
--   fqn      : object_level_cleaner.typeFqn と等号で結合できる
--   refFqn   : 参照先が解析対象内の場合のみ値が入る。外部は '-'
-- ============================================================

DROP TABLE IF EXISTS type_level_cleaner;

CREATE TABLE type_level_cleaner (
    n              INTEGER NOT NULL,

    -- 型の位置と名前
    filePath       TEXT    NOT NULL,
    typeName       TEXT    NOT NULL,  -- 単純名
    packageName    TEXT    NOT NULL,  -- パッケージ宣言が無い場合は '-'
    outerTypeName  TEXT    NOT NULL,  -- 直近の外側の型。無ければ '-'
    fqn            TEXT    NOT NULL,  -- パッケージ + 外側の型の連鎖 + 型名

    -- 型の種別
    typeKind       TEXT    NOT NULL,  -- CLASS / INTERFACE / ENUM / RECORD / UNKNOWN

    -- 継承関係（1件1行）
    refKind        TEXT    NOT NULL,  -- extends / implements / '-'
    refIndex       INTEGER NOT NULL,  -- 記述順。関係が無い場合は -1
    refName        TEXT    NOT NULL,  -- ソースの記述どおりの型名
    refFqn         TEXT    NOT NULL,  -- 解決できた場合の完全修飾名。できなければ '-'

    -- 参考
    constantCount  INTEGER NOT NULL,  -- この型が持つ定数行の件数

    PRIMARY KEY (n)
);
