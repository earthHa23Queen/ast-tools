-- ============================================================
-- no.49 mlc（L1 全件取得）
--
-- method_level_cleaner の全件取得ビュー。
-- 他のビューは、テーブルを直接参照せず必ずこのビューを経由する。
-- 加工・絞り込みは行わない。
--
-- rowType で3種類の行を区別する。
--   BASE : ASTの行1件につき1行
--   ITEM : case の複数ラベル、マルチキャッチの型
--   SLOT : arg1〜20 を1スロット1行に展開したもの
--
-- 行の粒度が混在するため、参照側では必ず rowType で絞ること。
-- ============================================================

CREATE VIEW IF NOT EXISTS mlc AS
SELECT
    n,
    rowType,
    rowKind,
    filePath,
    className,
    methodName,
    process1,
    process2,
    process3,
    process4,
    process5,
    process6,
    process7,
    process8,
    process9,
    processContent,
    role,
    returnType,
    methodType,
    accessModifier,
    controlKind,
    controlText,
    controlText2,
    controlText3,
    catchTypeCount,
    mtStatic,
    mtAbstract,
    mtSynchronized,
    mtFinal,
    mtRecord,
    mtImplicit,
    amVisibility,
    amAbstract,
    amDefault,
    amNative,
    amStrictfp,
    unknownModifiers,
    itemKind,
    itemIndex,
    itemText,
    slotIndex,
    slotRaw,
    argName,
    argTypeRaw,
    argIsFinal,
    argIsVarArgs,
    argAnnotationsRaw,
    constName,
    constValue,
    constValueState,
    refKind,
    refName,
    enumConstName
FROM method_level_cleaner
;
