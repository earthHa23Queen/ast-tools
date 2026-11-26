-- ============================================================
-- no.88 v_config（L4a 入力の確定）
--
-- ast_db_config の scope を解決した設定値。
-- 言語別の行があればそれを、無ければ global の行を返す。
--
-- 他のビューは cfg を直接見ず、必ずこのビューを参照する。
--
-- 参照の例
--   品質レベル       : (SELECT config_value FROM v_config WHERE config_key = 'quality_level')
--   型ツリーの深さ   : (SELECT config_value FROM v_config WHERE config_key = 'dto_expand_depth')
--   対象言語         : (SELECT config_value FROM v_config WHERE config_key = 'target_language')
--
-- 数値として使う場合は CAST が必要（SQLiteは無型のため、
-- value_type を見て判断する）。
--
-- 注意
--   quality_level は、プロンプト側の {{PROJECT_QUALITY_LEVEL}} と
--   同じ config.json から供給される。
--   候補の絞り込みに使う値と、AIへ伝える値が必ず一致すること。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_config AS
SELECT
    c.config_key,
    c.config_value,
    c.value_type,
    c.scope,
    c.memo
FROM cfg c
WHERE c.scope = (
        SELECT c2.scope
        FROM cfg c2
        WHERE c2.config_key = c.config_key
        ORDER BY
            CASE WHEN c2.scope = 'global' THEN 1 ELSE 0 END,
            c2.scope
        LIMIT 1
    )
;
