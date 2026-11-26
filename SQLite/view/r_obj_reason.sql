-- ============================================================
-- no.164 r_obj_reason（L2 特殊行抽出）
--
-- 型を確定できなかったノードの、確定できなかった理由。
--
-- 対象
--   typeState が UNRESOLVED / PARSE_ERROR のノード。
--
-- unresolvedReason
--   TYPE_VARIABLE … 型変数（T など）
--   WILDCARD      … ワイルドカード（?）
--   UNKNOWN_TYPE  … 解析対象にも lang_data_models にも無い型
--   -             … 理由なし（PARSE_ERROR）
--
-- 列を (rootId, rawType) までに絞る理由
--   u_input には nodeId が無い。同じ根の中で rawType が同じノードは、
--   同じクラスの同じメソッドの中の同じ型の式であり、理由も同じになる。
-- ============================================================

CREATE VIEW IF NOT EXISTS r_obj_reason AS
SELECT DISTINCT
    rootId,
    rawType,
    unresolvedReason
FROM olc
WHERE typeState IN ('UNRESOLVED', 'PARSE_ERROR')
;
