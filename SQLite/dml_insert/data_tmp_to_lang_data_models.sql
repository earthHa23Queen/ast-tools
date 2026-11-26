-- ============================================================
-- no.40 data_tmp_to_lang_data_models
--
-- 型と convModel の対応表を、一時表から本体テーブルへ移送する。
--
-- min_value / max_value は、現状では言語の物理制約ではなく
-- 慣例的な基準値が入っている（String の 1〜255 など）。
-- この位置づけの見直し（null可否の列、不足している型の追加、
-- 基準値の出所と優先度）は別議論として据え置いている。
--
-- 未設定は -1 で入っているため、そのまま CAST する。
-- ============================================================

INSERT INTO lang_data_models (
    n,
    language,
    data_model,
    memo,
    conv_model,
    min_value,
    max_value
)
SELECT
    CAST(n AS integer),
    language,
    data_model,
    memo,
    conv_model,
    CAST(min_value AS integer),
    CAST(max_value AS integer)
FROM lang_data_models_tmp
ORDER BY CAST(n AS integer)
;
