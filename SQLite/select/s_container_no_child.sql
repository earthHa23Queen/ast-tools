-- ============================================================
-- no.217 s_container_no_child
--
-- 要素の子行を出力しないコンテナの一覧（ex_container_no_child）のエクスポート。
-- 実行: exportDataInstruction.sh
-- 出力: caseNo / dataId / targetId / convModel / referenceType / missingChild / childState
--       コード生成の AI は、ここに載ったコンテナの要素数をランタイム（getContainerSize）から取得し、
--       要素は生成するコードが作る。
--
-- 並びは caseNo → dataId の順に固定する。
-- ============================================================

SELECT *
FROM ex_container_no_child
ORDER BY
    caseNo,
    dataId
;
