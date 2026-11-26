-- ============================================================
-- no.25 create_ast_db_config
--
-- ASTツール専用データベースの設定値を保持する。
-- 縦持ち（キーバリュー）とし、設定項目が増えても列は変えない。
--
-- 投入は dml_insert/set_ast_db_config.sql（シェルが config.json から読む）。
-- 参照は v_config ビュー経由とし、他のビューは v_config だけを見る。
--
-- scope
--   'global' … 全言語共通
--   言語名   … その言語のみ（global より優先される）
--
-- 当面の設定項目
--   quality_level       … プロジェクト品質要求水準（1〜9）
--   target_language     … 解析対象言語
--   dto_expand_depth    … 型ツリーの展開上限（8で固定）
--
-- 注意
--   quality_level は、プロンプト側の {{PROJECT_QUALITY_LEVEL}} と同じ
--   config.json から供給される。DB側とプロンプト側で値がずれないこと。
-- ============================================================

CREATE TABLE IF NOT EXISTS ast_db_config (
    config_key    TEXT NOT NULL,
    scope         TEXT NOT NULL DEFAULT 'global',
    config_value  TEXT NOT NULL,
    value_type    TEXT NOT NULL DEFAULT 'string',  -- string / integer
    memo          TEXT NOT NULL DEFAULT '-',

    PRIMARY KEY (config_key, scope)
);
