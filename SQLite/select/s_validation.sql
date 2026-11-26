-- ============================================================
-- no.146 s_validation
--
-- 検証結果のエクスポート。
-- 実行: refreshValidation.sh
-- 出力: 検証で見つかった問題1件を1行とする CSV
--       （ngName / caseNo / targetId / detail）。0行なら問題なし。
--
-- 並びは、検証の種類 → CaseNo → 対象の順に固定する。
-- ============================================================

SELECT *
FROM u_ng
ORDER BY
    ngName,
    caseNo,
    targetId
;
