-- ============================================================
-- no.95 v_null_rule（L4a 入力の確定）
--
-- null 可否を、アノテーションと型の物理制約から確定する。
--
-- NULL_RULE（アノテーション由来）
--   null禁止   … @NotNull / @NonNull 系
--   空禁止     … @NotEmpty
--   空白禁止   … @NotBlank
--   null可     … @Nullable
--   '-'        … 該当するアノテーションが無い
--
-- @NonNull 系は、ライブラリ（Lombok / Spring / JSR305）によらず
-- null禁止 に統一している。設計者の意図はいずれも一致しているため。
-- 実行時の振る舞いの違い（Lombokは例外が発生し、Springは何も起きない）は
-- 期待結果側の問題であり、NULL_RULE_SOURCE を根拠に後段で判断する。
--
-- canBeNull
--   null を渡せるかどうか。
--   プリミティブ型（baseType が int / long / boolean など小文字の型）は
--   言語仕様上 null を渡せないため、
--   アノテーションの有無にかかわらず 0 となる。
--   convModel は NUMBER / DECIMAL のようにラッパー型（Integer など）と
--   プリミティブを区別できないため、baseType で判定する。
--   （別冊2 F200 §9.3 の事前判定に相当する）
--
-- emptyExpectation
--   空文字を渡したときの期待結果の方向。
--   空白禁止・空禁止であれば異常、それ以外は不明。
--   Y軸の length_empty の期待結果を決める材料となる。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_null_rule AS
SELECT
    b.inputKey,
    b.inputKind,
    b.filePath,
    b.className,
    b.methodName,
    b.process1,
    b.argIndex,
    b.valueName,

    f.NULL_RULE,
    f.NULL_RULE_SOURCE,
    f.BIND_REQUIRED,
    f.BIND_DEFAULT_VALUE,

    c.convModel,
    c.typeState,

    -- プリミティブ型は null を渡せない
    CASE
        WHEN c.baseType IN ('int', 'long', 'short', 'byte', 'double', 'float', 'boolean', 'char')
             AND c.isArray = 0
        THEN 0
        ELSE 1
    END AS canBeNull,

    CASE
        WHEN f.NULL_RULE IN ('空白禁止', '空禁止') THEN '異常'
        WHEN f.NULL_RULE = 'null可'               THEN '不明'
        ELSE '不明'
    END AS emptyExpectation
FROM v_bound b
LEFT JOIN r_param f
    ON b.inputKind = 'parameter'
   AND f.filePath = b.filePath
   AND f.className = b.className
   AND f.process1 = b.process1
   AND f.argIndex = b.argIndex
LEFT JOIN v_conv c
    ON c.rootId = b.objectRootId
;
