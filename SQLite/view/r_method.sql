-- ============================================================
-- no.67 r_method（L2 特殊行の抽出）
--
-- メソッド1件につき1行。BASE × argument の行を抽出する。
--
-- ASTの「引数行」は、1メソッドに必ず1行存在するため、
-- メソッドの存在証明を兼ねている。したがってこの抽出が
-- テスト対象の母集団になる。
--
-- 除外
--   空ファイル行（process1 = 0）は型宣言が無いファイルの代表行であり、
--   メソッドではないため rowKind で自動的に除かれる。
--
-- キー
--   filePath + className + process1 がメソッドの一意キー。
--   methodName はオーバーロードで重複するため、単独では使わない。
--   コンストラクタは methodName が 'Constructor{n}' となる。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_method AS
SELECT
    filePath,
    className,
    methodName,
    process1,
    role,
    returnType,
    methodType,
    accessModifier,
    mtStatic,
    mtAbstract,
    mtSynchronized,
    mtFinal,
    mtRecord,
    mtImplicit,
    amVisibility,
    amAbstract,
    amDefault,
    amNative,
    amStrictfp,
    unknownModifiers
FROM mlc
WHERE rowType = 'BASE'
  AND rowKind = 'argument'
;
