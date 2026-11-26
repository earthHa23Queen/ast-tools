-- ============================================================
-- no.79 r_implements（L2 特殊行の抽出）
--
-- implements 関係を1件1行で抽出する。
--
-- 対象
--   クラス・enum・record が実装した interface（0〜n件）
--
-- refFqn は、参照先が解析対象内である場合にのみ値が入る。
--
-- 用途
--   ・依存先（コラボレータ）がどの interface を実装しているかの確認
--   ・定数インターフェースを実装している型の特定
--     （継承した定数の解決自体は Cleaner で完了済み）
-- ============================================================

CREATE VIEW IF NOT EXISTS r_implements AS
SELECT
    filePath,
    typeName,
    fqn,
    typeKind,
    refIndex,
    refName,
    refFqn
FROM tlc
WHERE refKind = 'implements'
;
