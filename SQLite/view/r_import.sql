-- ============================================================
-- no.66 r_import（L2 特殊行の抽出）
--
-- import の行（importIndex <> -1）のみを抽出する。
--
-- import はファイル単位の情報であるため、
-- ファイル行（className = '-'）にのみ実際の値が入る。
--
-- 注意
--   importに無いことは「解析対象外の型」を意味しない。
--   java.lang、同じパッケージ、同じファイル内の型は import に現れず、
--   コード中で完全修飾名を直接書いた場合も現れない。
--   参照側でこの点を取り違えないこと。
--
-- importTypeName は型の単純名。等号で型名と照合できる。
-- 型のワイルドカード（import a.b.*）は、パッケージか型かが
-- 確定しないため '-' が入る。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_import AS
SELECT
    filePath,
    importIndex,
    importRaw,
    importName,
    isStatic,
    isWildcard,
    importTypeName,
    importMemberName
FROM sfc
WHERE importIndex <> -1
;
