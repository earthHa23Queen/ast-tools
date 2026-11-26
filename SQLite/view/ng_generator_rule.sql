-- ============================================================
-- no.137 ng_generator_rule（L5 検証）
--
-- generatorRule が、観点IDと一致していないケースを検出する。
--
-- 正しい形（プロンプト §24）
--   X=<観点ID_X>|Y=<観点ID_Y>|Z=<観点ID_Z>
--   区切りは '|'、空白なし、順序固定。使わない軸は '-'。
--   例: X=-|Y=length_max_plus_1|Z=-
--
-- 出力は「ケース × 期待する generatorRule × 実際の generatorRule」。
--
-- 補足
--   ex_data_instruction の mirrorX / Y / Z は spec の観点IDをそのまま
--   写すため、generatorRule と突き合わせても新しい情報は得られない。
--   このビューは spec_data（CaseNo を連結した spec を投入した表）だけで判定する。
-- ============================================================

CREATE VIEW IF NOT EXISTS ng_generator_rule AS
SELECT
    s.CaseNo AS caseNo,
    'X=' || COALESCE(s.観点ID_X, '') ||
    '|Y=' || COALESCE(s.観点ID_Y, '') ||
    '|Z=' || COALESCE(s.観点ID_Z, '') AS expectedRule,
    s.generatorRule AS actualRule
FROM spec_data s
WHERE COALESCE(s.generatorRule, '') <>
      'X=' || COALESCE(s.観点ID_X, '') ||
      '|Y=' || COALESCE(s.観点ID_Y, '') ||
      '|Z=' || COALESCE(s.観点ID_Z, '')
;
