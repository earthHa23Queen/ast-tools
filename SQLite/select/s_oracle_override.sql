-- ============================================================
-- no.214 s_oracle_override
--
-- オラクルの書き換えの記録のエクスポート。
-- 実行: refreshValidation.sh
-- 出力: test_spec_oracle_override.csv
--       SQL が確定した値と AI が書いた値が食い違った判定1件を1行とする
--       （changeKind が 置換 / 追加 / 除外 / FAIL修正 の行）。
--
-- ng ではない。SQL が自分で正しい値を決めた行である。
-- エビデンス（書き換えの記録）として残す。
--
-- 並びは、CaseNo → 連番の順に固定する。
-- ============================================================

SELECT *
FROM ex_oracle_override
ORDER BY
    caseNo,
    seq
;
