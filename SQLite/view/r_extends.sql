-- ============================================================
-- no.78 r_extends（L2 特殊行の抽出）
--
-- extends 関係を1件1行で抽出する。
--
-- 対象
--   クラスの上位クラス（0〜1件）
--   interface の上位 interface（0〜n件）
--
-- refFqn は、参照先が解析対象内である場合にのみ値が入る。
-- JDKやライブラリの型（Serializable、Number など）は '-' となる。
-- これは解決の失敗ではなく、解析対象外であることを示す。
--
-- 用途
--   ・継承した定数の探索経路の確認（解決自体は Cleaner で完了済み）
--   ・抽象クラスを継承したテスト用の実装が必要かどうかの判断
-- ============================================================

CREATE VIEW IF NOT EXISTS r_extends AS
SELECT
    filePath,
    typeName,
    fqn,
    typeKind,
    refIndex,
    refName,
    refFqn
FROM tlc
WHERE refKind = 'extends'
;
