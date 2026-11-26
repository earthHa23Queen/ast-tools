-- ============================================================
-- no.3 create_method_level_cleaner
--
-- Cleaner出力 method_level_cleaner.csv の本体テーブル。
--
-- rowType で3種類の行を区別する。
--   BASE : ASTの行1件につき1行。制御構造の種類・中身、修飾子の語彙ごとの列を持つ
--   ITEM : case の複数ラベル、マルチキャッチの型を展開した行
--   SLOT : arg1〜20 を1スロット1行に展開した行
--
-- rowKind は元のASTの行種別。
--   argument / structure / enum / const / type / emptyFile
--
-- 座標（process1〜9）は桁上げ式。深さ・親子関係・兄弟の順序は、
-- この列を使ってSQL側で導出する（Cleanerでは加工しない）。
--   構造行   : process2 >= 1
--   引数行   : process2 = 0
--   enum行   : process2 = -1
--   定数行   : process2 = -2
--   型情報行 : process2 = -3
--
-- 未使用の列は '-'（文字列）/ -1（数値）。
-- ============================================================

DROP TABLE IF EXISTS method_level_cleaner;

CREATE TABLE method_level_cleaner (
    n                  INTEGER NOT NULL,

    -- 行の種別
    rowType            TEXT    NOT NULL,  -- BASE / ITEM / SLOT
    rowKind            TEXT    NOT NULL,  -- argument / structure / enum / const / type / emptyFile

    -- 位置
    filePath           TEXT    NOT NULL,
    className          TEXT    NOT NULL,
    methodName         TEXT    NOT NULL,
    process1           INTEGER NOT NULL,
    process2           INTEGER NOT NULL,
    process3           INTEGER NOT NULL,
    process4           INTEGER NOT NULL,
    process5           INTEGER NOT NULL,
    process6           INTEGER NOT NULL,
    process7           INTEGER NOT NULL,
    process8           INTEGER NOT NULL,
    process9           INTEGER NOT NULL,
    processContent     TEXT    NOT NULL,  -- ASTの値をそのまま保持

    -- メソッドの属性（全行に繰り返し）
    role               TEXT    NOT NULL,  -- Javadoc。無ければ '記載なし'
    returnType         TEXT    NOT NULL,
    methodType         TEXT    NOT NULL,  -- ASTの値をそのまま保持
    accessModifier     TEXT    NOT NULL,  -- ASTの値をそのまま保持

    -- 制御構造（BASE × structure のみ）
    controlKind        TEXT    NOT NULL,  -- if/else if/else/for/foreach/while/do/case/default/try/catch/finally
    controlText        TEXT    NOT NULL,  -- 条件式 / forの初期化 / foreachの変数宣言
    controlText2       TEXT    NOT NULL,  -- forの条件 / foreachの反復対象
    controlText3       TEXT    NOT NULL,  -- forの更新
    catchTypeCount     INTEGER NOT NULL,  -- catchの型の数。それ以外は -1

    -- methodType の語彙ごとの列
    mtStatic           TEXT    NOT NULL,  -- '静的' / '-'
    mtAbstract         TEXT    NOT NULL,  -- '抽象' / '-'
    mtSynchronized     TEXT    NOT NULL,  -- 'synchronized' / '-'
    mtFinal            TEXT    NOT NULL,  -- 'final' / '-'
    mtRecord           TEXT    NOT NULL,  -- 'record' / '-'
    mtImplicit         TEXT    NOT NULL,  -- '暗黙' / '-'

    -- accessModifier の語彙ごとの列
    amVisibility       TEXT    NOT NULL,  -- public/protected/private/'-'
    amAbstract         TEXT    NOT NULL,  -- 'abstract' / '-'（明示されたキーワードのみ）
    amDefault          TEXT    NOT NULL,  -- 'default' / '-'
    amNative           TEXT    NOT NULL,  -- 'native' / '-'
    amStrictfp         TEXT    NOT NULL,  -- 'strictfp' / '-'
    unknownModifiers   TEXT    NOT NULL,  -- 語彙に無い修飾子

    -- ITEM 行（case のラベル / catch の型）
    itemKind           TEXT    NOT NULL,  -- caseLabel / catchType / '-'
    itemIndex          INTEGER NOT NULL,  -- 記述順。それ以外は -1
    itemText           TEXT    NOT NULL,

    -- SLOT 行（arg1〜20 の展開）
    slotIndex          INTEGER NOT NULL,  -- 引数行=列番号 / 特殊行=process3*20+列番号
    slotRaw            TEXT    NOT NULL,

    -- SLOT × argument
    argName            TEXT    NOT NULL,
    argTypeRaw         TEXT    NOT NULL,
    argIsFinal         INTEGER NOT NULL,  -- 0/1
    argIsVarArgs       INTEGER NOT NULL,  -- 0/1
    argAnnotationsRaw  TEXT    NOT NULL,

    -- SLOT × const
    constName          TEXT    NOT NULL,
    constValue         INTEGER NOT NULL,  -- 数値化できない場合は -1
    constValueState    TEXT    NOT NULL,  -- 確定 / 未解決 / PARSE_ERROR / '-'

    -- SLOT × type
    refKind            TEXT    NOT NULL,  -- package / outer / extends / implements / kind / typeparam / methodtypeparam
    refName            TEXT    NOT NULL,

    -- SLOT × enum
    enumConstName      TEXT    NOT NULL,

    PRIMARY KEY (n)
);
