-- ============================================================
-- no.125 ex_prompt_header（L6 エクスポート）
--
-- プロンプトに差し込む設定値を、1行にまとめる。
--
--   quality_level    … 品質レベル（{{PROJECT_QUALITY_LEVEL}} に対応）
--   language         … 対象言語
--   dto_expand_depth … 型ツリーの展開上限
--
-- 候補の絞り込み（v_axis_x）に使った値と、AI へ伝える値を
-- 一致させるため、どちらも v_config（同じ config.json 由来）を参照する。
-- ============================================================

CREATE VIEW IF NOT EXISTS ex_prompt_header AS
SELECT
    (SELECT config_value FROM v_config WHERE config_key = 'quality_level')    AS quality_level,
    (SELECT config_value FROM v_config WHERE config_key = 'target_language')  AS language,
    (SELECT config_value FROM v_config WHERE config_key = 'dto_expand_depth') AS dto_expand_depth
;
