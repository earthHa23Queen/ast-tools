package com.ast_tool.cleaner;

/**
 * ImportInfo
 * import宣言1件を構成要素に分解したもの。
 *
 * ASTツール側でコメントを除いて出力しているため、各要素は
 * `import [static ]名前[.*];` の形式に限られる。Javaの名前には空白も `/` も
 * 含まれないため、文字列規則で確定的に分解できる（構文解析は不要）。
 */
public final class ImportInfo {

    public final String raw;
    public final String name; // import・static・;・.* を除いた名前
    public final boolean isStatic;
    public final boolean isWildcard;
    public final String typeName; // 型の単純名。型のワイルドカードは "-"
    public final String memberName; // 単一のstatic importのメンバー名。それ以外は "-"

    private ImportInfo(String raw, String name, boolean isStatic, boolean isWildcard,
            String typeName, String memberName) {
        this.raw = raw;
        this.name = name;
        this.isStatic = isStatic;
        this.isWildcard = isWildcard;
        this.typeName = typeName;
        this.memberName = memberName;
    }

    public static ImportInfo parse(String rawText) {
        String raw = rawText == null ? "" : rawText.trim();
        String text = raw;

        if (text.startsWith("import")) {
            text = text.substring("import".length()).trim();
        }
        boolean isStatic = false;
        if (text.startsWith("static")) {
            isStatic = true;
            text = text.substring("static".length()).trim();
        }
        if (text.endsWith(";")) {
            text = text.substring(0, text.length() - 1).trim();
        }
        boolean isWildcard = false;
        if (text.endsWith(".*")) {
            isWildcard = true;
            text = text.substring(0, text.length() - 2).trim();
        }

        String name = text;
        String typeName = CsvUtil.HYPHEN;
        String memberName = CsvUtil.HYPHEN;

        String[] parts = name.isEmpty() ? new String[0] : name.split("\\.");
        if (parts.length > 0) {
            String last = parts[parts.length - 1];
            if (isStatic && isWildcard) {
                // import static a.b.Const.*;
                typeName = last;
            } else if (isStatic) {
                // import static a.b.Const.MAX;
                memberName = last;
                if (parts.length >= 2) {
                    typeName = parts[parts.length - 2];
                }
            } else if (isWildcard) {
                // import a.b.*; はパッケージか型かが確定しないため型名を持たない
                typeName = CsvUtil.HYPHEN;
            } else {
                // import a.b.List;
                typeName = last;
            }
        }

        return new ImportInfo(raw, name, isStatic, isWildcard, typeName, memberName);
    }

    /** static import を除いた、型としてインポートされている名前（完全修飾名） */
    public boolean isSingleTypeImport() {
        return !isStatic && !isWildcard;
    }
}
