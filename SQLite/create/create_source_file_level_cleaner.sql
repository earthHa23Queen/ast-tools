-- ============================================================
-- no.1 create_source_file_level_cleaner
--
-- Cleaner出力 source_file_level_cleaner.csv の本体テーブル。
-- importList を1要素1行に展開したもの。
-- import が無い行（クラス行・import無しのファイル行）は、
-- importIndex = -1 / import系の列が '-' で1行だけ存在する。
--
-- キー: n（Cleaner内の連番。実行ごとに振り直される）
-- 結合キー: filePath（method/field 側の filePath と等号で結合できる）
-- ============================================================

DROP TABLE IF EXISTS source_file_level_cleaner;

CREATE TABLE source_file_level_cleaner (
    n                 INTEGER NOT NULL,

    -- ファイルの位置
    appName           TEXT    NOT NULL,
    fileName          TEXT    NOT NULL,
    directoryPath     TEXT    NOT NULL,
    filePath          TEXT    NOT NULL,  -- directoryPath + '/' + fileName

    -- スコープ
    className         TEXT    NOT NULL,  -- '-' はファイル行（クラス外）

    -- 件数（クラス行にのみ実際の値。ファイル行は lineCount のみ有効）
    lineCount         INTEGER NOT NULL,  -- ファイル行=最終行番号 / クラス行=-1
    methodCount       INTEGER NOT NULL,
    variableCount     INTEGER NOT NULL,
    constantCount     INTEGER NOT NULL,

    -- import（1要素1行）
    importIndex       INTEGER NOT NULL,  -- -1 は import の行ではない
    importRaw         TEXT    NOT NULL,  -- 元の記述（import a.b.C;）
    importName        TEXT    NOT NULL,  -- import/static/;/.* を除いた名前
    isStatic          INTEGER NOT NULL,  -- 0/1
    isWildcard        INTEGER NOT NULL,  -- 0/1
    importTypeName    TEXT    NOT NULL,  -- 型の単純名。型のワイルドカードは '-'
    importMemberName  TEXT    NOT NULL,  -- 単一のstatic importのメンバー名。それ以外は '-'

    PRIMARY KEY (n)
);
