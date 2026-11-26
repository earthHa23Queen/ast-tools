-- ============================================================
-- no.159 v_default_bound（L4a 入力の確定）
--
-- アノテーションが無い入力（境界値の状態が '-'）に使う、既定の境界値。
-- convModel × Y のルートごとに、既定の下限・上限を返す。
--
-- 出どころ
--   ・文字数・要素数・桁数 … lang_data_models の min_value / max_value
--                            （対象言語の行。convModel ごとに同じ値）
--   ・FILE のファイル名の長さ … lang_data_models の FILE の min_value / max_value
--   ・FILE の容量 … config.json の fileVolumeMin / fileVolumeMax
--                   （未設定は 1 〜 102400 バイト = 100KB）
--   min_value / max_value が負（-1 = 該当なし）の convModel は返さない。
--
-- ルートとの対応
--   STRING / CHAR            → value_length
--   COLLECTION / SET / MAP   → array_length
--   NUMBER / DECIMAL         → digit_length
--   FILE                     → filename_length / filevolume_size
--   NUMBER / DECIMAL の value_length（値の範囲）は既定値を持たない。
--
-- 注意
--   これは実際の制約ではなく、テストの範囲を決めるための既定値である。
--   既定値の上限を超える値で例外になるとは限らない。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_default_bound AS
SELECT
    g.conv_model AS convModel,
    m.root_id,
    g.minValue AS defMin,
    g.maxValue AS defMax
FROM (
    SELECT
        conv_model,
        MIN(min_value) AS minValue,
        MAX(max_value) AS maxValue
    FROM lang
    WHERE language = (SELECT config_value FROM v_config WHERE config_key = 'target_language')
      AND min_value >= 0
      AND max_value >= 0
    GROUP BY conv_model
) g
JOIN (
    SELECT 'STRING' AS convModel, 'value_length' AS root_id
    UNION ALL SELECT 'CHAR', 'value_length'
    UNION ALL SELECT 'COLLECTION', 'array_length'
    UNION ALL SELECT 'SET', 'array_length'
    UNION ALL SELECT 'MAP', 'array_length'
    UNION ALL SELECT 'NUMBER', 'digit_length'
    UNION ALL SELECT 'DECIMAL', 'digit_length'
    UNION ALL SELECT 'FILE', 'filename_length'
) m
    ON m.convModel = g.conv_model

UNION ALL

SELECT
    'FILE' AS convModel,
    'filevolume_size' AS root_id,
    CAST(COALESCE((SELECT config_value FROM v_config WHERE config_key = 'file_volume_min'), '1') AS INTEGER) AS defMin,
    CAST(COALESCE((SELECT config_value FROM v_config WHERE config_key = 'file_volume_max'), '102400') AS INTEGER) AS defMax
;
