package com.ast_tool.cleaner;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;

/**
 * TypeIndex
 * 型情報行（process2=-3）・定数行（process2=-2）・import から、
 * 型の索引を組み立て、型名の特定と定数参照の解決を行う。
 *
 * ASTツールは名前の解決を行わない（事実の出力にとどめる）ため、
 * 解決はここで行う。確定できない場合は推測せず「未解決」とする。
 */
public final class TypeIndex {

    /** 解決の状態 */
    public static final String STATE_NONE = "-";
    public static final String STATE_RESOLVED = "確定";
    public static final String STATE_UNRESOLVED = "未解決";
    public static final String STATE_EXCLUDED = "対象外";

    public static class TypeInfo {
        public String filePath = "";
        public String typeName = "";
        public String packageName = CsvUtil.HYPHEN;
        public String outerTypeName = CsvUtil.HYPHEN;
        public String fqn = "";
        public String typeKind = "UNKNOWN";
        public final List<String> extendsNames = new ArrayList<>();
        public final List<String> implementsNames = new ArrayList<>();
        /** 定数名 → 宣言のテキスト（リテラル部分） */
        public final Map<String, String> constants = new LinkedHashMap<>();
        /** ASTの型情報行（kind）に書かれた型の種別。無ければ空（従来の推測へフォールバックする） */
        public String declaredKind = "";
        /** 型自身の型パラメータの名前（typeparam）。上限の記述は名前の後ろに続くため、名前だけを持つ */
        public final Set<String> typeParams = new LinkedHashSet<>();
        /** メソッド・コンストラクタの型パラメータの名前（methodtypeparam）。キーはそのメソッドの process1 */
        public final Map<Integer, Set<String>> methodTypeParams = new HashMap<>();

        public String key() {
            return filePath + "|" + typeName;
        }
    }

    /** 定数解決の結果 */
    public static class ConstantResult {
        public final String state;
        public final Long value;

        ConstantResult(String state, Long value) {
            this.state = state;
            this.value = value;
        }

        public boolean isResolved() {
            return STATE_RESOLVED.equals(state);
        }
    }

    private final Map<String, TypeInfo> byKey = new LinkedHashMap<>();
    private final Map<String, List<TypeInfo>> bySimpleName = new HashMap<>();
    private final Map<String, TypeInfo> byFqn = new HashMap<>();
    private final Map<String, List<ImportInfo>> importsByFilePath = new HashMap<>();
    private final AnnotationConfig annotationConfig;

    private TypeIndex(AnnotationConfig annotationConfig) {
        this.annotationConfig = annotationConfig;
    }

    // ===================================================================
    // 構築
    // ===================================================================

    public static TypeIndex build(
            List<Map<String, String>> sourceRows,
            List<Map<String, String>> methodRows,
            AnnotationConfig annotationConfig) {

        TypeIndex index = new TypeIndex(annotationConfig);

        // --- import ---
        for (Map<String, String> row : sourceRows) {
            String className = CsvUtil.get(row, "className", CsvUtil.HYPHEN);
            if (!CsvUtil.HYPHEN.equals(className)) {
                continue; // ファイル行にのみ実際の値が入る
            }
            String importList = CsvUtil.get(row, "importList", CsvUtil.HYPHEN);
            if (CsvUtil.HYPHEN.equals(importList)) {
                continue;
            }
            String filePath = filePathOf(row);
            List<ImportInfo> imports = new ArrayList<>();
            for (String raw : importList.split(" / ")) {
                if (!raw.isBlank()) {
                    imports.add(ImportInfo.parse(raw));
                }
            }
            index.importsByFilePath.put(filePath, imports);
        }

        // --- 型情報行・定数行 ---
        for (Map<String, String> row : methodRows) {
            RowKind kind = RowKind.of(row);
            if (kind != RowKind.TYPE && kind != RowKind.CONST) {
                continue;
            }
            String filePath = CsvUtil.get(row, "filePath", "");
            String typeName = CsvUtil.get(row, "className", "");
            TypeInfo info = index.byKey.computeIfAbsent(filePath + "|" + typeName, k -> {
                TypeInfo created = new TypeInfo();
                created.filePath = filePath;
                created.typeName = typeName;
                return created;
            });

            for (String slot : slotsOf(row)) {
                if (kind == RowKind.TYPE) {
                    applyTypeInfoSlot(info, slot);
                } else {
                    applyConstantSlot(info, slot);
                }
            }
        }

        // --- 型の種別と完全修飾名 ---
        index.resolveTypeKinds(methodRows);
        index.buildFqn();
        index.buildSimpleNameIndex();

        return index;
    }

    /** ソースファイル行の directoryPath + fileName から、method/field 側の filePath を組み立てる */
    public static String filePathOf(Map<String, String> sourceRow) {
        String dir = CsvUtil.get(sourceRow, "directoryPath", "");
        String file = CsvUtil.get(sourceRow, "fileName", "");
        while (dir.endsWith("/")) {
            dir = dir.substring(0, dir.length() - 1);
        }
        return dir + "/" + file;
    }

    /** arg1〜20 のうち、埋め草でないスロットを順に返す */
    public static List<String> slotsOf(Map<String, String> row) {
        List<String> slots = new ArrayList<>();
        for (int i = 1; i <= 20; i++) {
            String value = row.get("arg" + i);
            if (value == null || value.isEmpty() || CsvUtil.HYPHEN.equals(value)) {
                continue;
            }
            slots.add(value);
        }
        return slots;
    }

    private static void applyTypeInfoSlot(TypeInfo info, String slot) {
        int space = slot.indexOf(' ');
        if (space < 0) {
            return;
        }
        String keyword = slot.substring(0, space).trim();
        String name = slot.substring(space + 1).trim();
        switch (keyword) {
            case "package":
                info.packageName = name;
                break;
            case "outer":
                info.outerTypeName = name;
                break;
            case "extends":
                info.extendsNames.add(name);
                break;
            case "implements":
                info.implementsNames.add(name);
                break;
            case "kind":
                info.declaredKind = name;
                break;
            case "typeparam":
                // 例: "T extends Number & Comparable<T>" → T
                info.typeParams.add(firstToken(name));
                break;
            case "methodtypeparam": {
                // 例: "3 E extends Comparable<E>" → process1 = 3、名前 = E
                int gap = name.indexOf(' ');
                if (gap > 0) {
                    try {
                        int process1 = Integer.parseInt(name.substring(0, gap).trim());
                        info.methodTypeParams
                                .computeIfAbsent(process1, k -> new LinkedHashSet<>())
                                .add(firstToken(name.substring(gap + 1).trim()));
                    } catch (NumberFormatException ignored) {
                        // 形式が想定外の行は読み飛ばす
                    }
                }
                break;
            }
            default:
                break;
        }
    }

    private static String firstToken(String text) {
        String trimmed = text.trim();
        int gap = trimmed.indexOf(' ');
        return gap < 0 ? trimmed : trimmed.substring(0, gap);
    }

    private static void applyConstantSlot(TypeInfo info, String slot) {
        int eq = slot.indexOf('=');
        if (eq < 0) {
            return;
        }
        String name = slot.substring(0, eq).trim();
        String literal = slot.substring(eq + 1).trim();
        if (!name.isEmpty()) {
            info.constants.put(name, literal);
        }
    }

    /**
     * 型の種別を、既存の行から導出する。
     * 根拠が揃わない場合は UNKNOWN とし、推測で CLASS としない。
     */
    private void resolveTypeKinds(List<Map<String, String>> methodRows) {
        Set<String> hasEnumRow = new HashSet<>();
        Set<String> hasRecord = new HashSet<>();
        Set<String> hasInterfaceEvidence = new HashSet<>();
        Set<String> hasClassEvidence = new HashSet<>();

        for (Map<String, String> row : methodRows) {
            RowKind kind = RowKind.of(row);
            String key = CsvUtil.get(row, "filePath", "") + "|" + CsvUtil.get(row, "className", "");

            if (kind == RowKind.ENUM) {
                hasEnumRow.add(key);
                continue;
            }
            if (kind != RowKind.ARGUMENT) {
                continue;
            }

            String methodType = CsvUtil.get(row, "methodType", CsvUtil.HYPHEN);
            String access = CsvUtil.get(row, "accessModifier", CsvUtil.HYPHEN);
            String methodName = CsvUtil.get(row, "methodName", "");

            if (methodType.contains("record")) {
                hasRecord.add(key);
            }
            boolean abstractFlag = methodType.contains("抽象");
            boolean explicitAbstract = containsWord(access, "abstract");
            boolean hasDefault = containsWord(access, "default");

            if ((abstractFlag && !explicitAbstract) || hasDefault) {
                hasInterfaceEvidence.add(key);
            }
            boolean isConstructor = methodName.startsWith("Constructor");
            boolean plainMethod = !abstractFlag
                    && !hasDefault
                    && !containsWord(access, "static")
                    && !methodType.contains("静的");
            if (isConstructor || plainMethod) {
                hasClassEvidence.add(key);
            }
        }

        for (TypeInfo info : byKey.values()) {
            String key = info.key();
            // ASTが宣言から確定した種別があれば、それを使う（推測しない）
            if (!info.declaredKind.isEmpty()) {
                info.typeKind = info.declaredKind;
                continue;
            }
            if (hasEnumRow.contains(key)) {
                info.typeKind = "ENUM";
            } else if (hasRecord.contains(key)) {
                info.typeKind = "RECORD";
            } else if (hasInterfaceEvidence.contains(key)) {
                info.typeKind = "INTERFACE";
            } else if (hasClassEvidence.contains(key)) {
                info.typeKind = "CLASS";
            } else {
                info.typeKind = "UNKNOWN";
            }
        }
    }

    private static boolean containsWord(String text, String word) {
        for (String token : text.split("\\s+|\\+")) {
            if (token.equals(word)) {
                return true;
            }
        }
        return false;
    }

    /** パッケージ ＋ 外側の型の連鎖 ＋ 型名 で完全修飾名を組み立てる */
    private void buildFqn() {
        for (TypeInfo info : byKey.values()) {
            List<String> chain = new ArrayList<>();
            // typeName は同名衝突時に「外側.内側」へ修飾されている（ClassIdentity）。連鎖には単純名を使う
            chain.add(simpleOf(info.typeName));

            String outer = info.outerTypeName;
            Set<String> visited = new HashSet<>();
            while (outer != null && !CsvUtil.HYPHEN.equals(outer) && visited.add(outer)) {
                chain.add(0, simpleOf(outer));
                TypeInfo outerInfo = byKey.get(info.filePath + "|" + outer);
                outer = outerInfo == null ? CsvUtil.HYPHEN : outerInfo.outerTypeName;
            }

            String joined = String.join(".", chain);
            info.fqn = CsvUtil.HYPHEN.equals(info.packageName) || info.packageName.isEmpty()
                    ? joined
                    : info.packageName + "." + joined;
            byFqn.put(info.fqn, info);
        }
    }

    private void buildSimpleNameIndex() {
        for (TypeInfo info : byKey.values()) {
            bySimpleName.computeIfAbsent(simpleOf(info.typeName), k -> new ArrayList<>()).add(info);
        }
    }

    /** 「外側.内側」に修飾された typeName から、最後の単純名を取り出す */
    private static String simpleOf(String typeName) {
        int dot = typeName.lastIndexOf('.');
        return dot < 0 ? typeName : typeName.substring(dot + 1);
    }

    /** owner の直接のメンバー型（単純名）を探す。修飾された型名と、修飾されていない型名の両方に対応する */
    private TypeInfo findMember(TypeInfo owner, String simple) {
        TypeInfo qualified = byKey.get(owner.filePath + "|" + owner.typeName + "." + simple);
        if (qualified != null) {
            return qualified;
        }
        TypeInfo plain = byKey.get(owner.filePath + "|" + simple);
        if (plain != null && owner.typeName.equals(plain.outerTypeName)) {
            return plain;
        }
        return null;
    }

    /** 字句上の入れ子（自身 → 外側 → さらに外側）をたどり、単純名の型を探す。無ければ null */
    private TypeInfo resolveInScope(TypeInfo context, String simple) {
        Set<String> visited = new HashSet<>();
        TypeInfo current = context;
        while (current != null && visited.add(current.key())) {
            TypeInfo member = findMember(current, simple);
            if (member != null) {
                return member;
            }
            if (simpleOf(current.typeName).equals(simple)) {
                return current;
            }
            current = outerOf(current);
        }
        return null;
    }

    // ===================================================================
    // 参照
    // ===================================================================

    public java.util.Collection<TypeInfo> types() {
        return byKey.values();
    }

    public TypeInfo find(String filePath, String typeName) {
        return byKey.get(filePath + "|" + typeName);
    }

    public List<ImportInfo> importsOf(String filePath) {
        return importsByFilePath.getOrDefault(filePath, List.of());
    }

    /**
     * 名前が型変数（T など）かどうかを判定する。
     * そのメソッド（process1）の型パラメータ → 型自身の型パラメータ → 外側の型、の順に探す。
     * 型パラメータの宣言はASTが出力した事実のみを使い、名前の形から推測しない。
     */
    public boolean isTypeVariable(TypeInfo context, int process1, String name) {
        Set<String> visited = new HashSet<>();
        TypeInfo current = context;
        boolean first = true;
        while (current != null && visited.add(current.key())) {
            if (first) {
                Set<String> methodParams = current.methodTypeParams.get(process1);
                if (methodParams != null && methodParams.contains(name)) {
                    return true;
                }
                first = false;
            }
            if (current.typeParams.contains(name)) {
                return true;
            }
            current = outerOf(current);
        }
        return false;
    }

    /**
     * 修飾付きの型（Outer.Inner、p.q.Type）を、解析対象内の型として特定する。
     * 完全修飾名の一致 → 外側の型を特定した上での入れ子の型、の順。
     * どちらでもなければ empty（単純名だけで別の型に当てはめない）。
     */
    public Optional<TypeInfo> resolveQualified(TypeInfo context, String scopeText, String name) {
        TypeInfo exact = byFqn.get(scopeText + "." + name);
        if (exact != null) {
            return Optional.of(exact);
        }
        Optional<TypeInfo> owner = resolveTypeName(context, scopeText);
        if (owner.isPresent()) {
            TypeInfo nested = byFqn.get(owner.get().fqn + "." + name);
            if (nested != null) {
                return Optional.of(nested);
            }
        }
        return Optional.empty();
    }

    /** 解析対象内の型かどうかを、単純名で判定する（一意に決まる場合のみ） */
    public Optional<TypeInfo> findBySimpleName(String simpleName) {
        List<TypeInfo> candidates = bySimpleName.get(simpleName);
        if (candidates == null || candidates.size() != 1) {
            return Optional.empty();
        }
        return Optional.of(candidates.get(0));
    }

    /**
     * 型情報行に書かれた名前が、どの型を指すかを特定する。
     * 1. 同じファイル内の型 → 2. 単一の型インポート → 3. 同じパッケージ → 4. 単純名が一意
     */
    public Optional<TypeInfo> resolveTypeName(TypeInfo context, String written) {
        if (written == null || written.isBlank() || CsvUtil.HYPHEN.equals(written)) {
            return Optional.empty();
        }
        // 完全修飾名で書かれている場合は、まず完全一致を試す
        TypeInfo exact = byFqn.get(written);
        if (exact != null) {
            return Optional.of(exact);
        }

        int lastDot = written.lastIndexOf('.');
        String simple = lastDot >= 0 ? written.substring(lastDot + 1) : written;

        // 0. 入れ子の型（同名の型が同じファイルに複数ある場合を含む）
        if (context != null) {
            if (lastDot >= 0) {
                Optional<TypeInfo> owner = resolveTypeName(context, written.substring(0, lastDot));
                if (owner.isPresent()) {
                    TypeInfo member = findMember(owner.get(), simple);
                    if (member != null) {
                        return Optional.of(member);
                    }
                }
            } else {
                TypeInfo scoped = resolveInScope(context, simple);
                if (scoped != null) {
                    return Optional.of(scoped);
                }
            }
        }

        // 1. 同じファイル内
        if (context != null) {
            TypeInfo sameFile = byKey.get(context.filePath + "|" + simple);
            if (sameFile != null) {
                return Optional.of(sameFile);
            }
        }
        // 2. 単一の型インポート
        if (context != null) {
            for (ImportInfo imported : importsOf(context.filePath)) {
                if (imported.isSingleTypeImport() && simple.equals(imported.typeName)) {
                    TypeInfo byImport = byFqn.get(imported.name);
                    if (byImport != null) {
                        return Optional.of(byImport);
                    }
                }
            }
        }
        // 3. 同じパッケージ
        if (context != null) {
            List<TypeInfo> samePackage = new ArrayList<>();
            for (TypeInfo candidate : bySimpleName.getOrDefault(simple, List.of())) {
                if (candidate.packageName.equals(context.packageName)) {
                    samePackage.add(candidate);
                }
            }
            if (samePackage.size() == 1) {
                return Optional.of(samePackage.get(0));
            }
        }
        // 4. 単純名が一意
        return findBySimpleName(simple);
    }

    // ===================================================================
    // 定数参照の解決
    // ===================================================================

    /**
     * 修飾なしの名前、または修飾付きの名前（X.N）を解決する。
     * 自身の型 → 上位の型（近い順） → 外側の型 → static import の順で探索する。
     */
    public ConstantResult resolveConstant(TypeInfo context, String written) {
        if (written == null || written.isBlank()) {
            return new ConstantResult(STATE_UNRESOLVED, null);
        }

        // 既知の定数（解析対象外だが値が固定のもの）
        String known = annotationConfig.knownConstant(written);
        if (known != null) {
            Optional<Long> value = Literals.parseIntegerLiteral(known);
            return value.map(v -> new ConstantResult(STATE_RESOLVED, v))
                    .orElseGet(() -> new ConstantResult(STATE_UNRESOLVED, null));
        }

        int lastDot = written.lastIndexOf('.');
        if (lastDot >= 0) {
            String qualifier = written.substring(0, lastDot);
            String name = written.substring(lastDot + 1);
            Optional<TypeInfo> owner = resolveTypeName(context, qualifier);
            if (owner.isEmpty()) {
                return new ConstantResult(STATE_UNRESOLVED, null);
            }
            return searchWithSupertypes(owner.get(), name);
        }

        if (context == null) {
            return new ConstantResult(STATE_UNRESOLVED, null);
        }

        // 1〜2. 自身の型と、その上位の型
        ConstantResult own = searchWithSupertypes(context, written);
        if (own.isResolved()) {
            return own;
        }

        // 3. 外側の型（連鎖）
        TypeInfo outer = outerOf(context);
        Set<String> visited = new HashSet<>();
        while (outer != null && visited.add(outer.key())) {
            ConstantResult result = searchWithSupertypes(outer, written);
            if (result.isResolved()) {
                return result;
            }
            outer = outerOf(outer);
        }

        // 4〜5. static import（単一・ワイルドカード）
        for (ImportInfo imported : importsOf(context.filePath)) {
            if (!imported.isStatic) {
                continue;
            }
            if (!imported.isWildcard && !written.equals(imported.memberName)) {
                continue;
            }
            Optional<TypeInfo> owner = resolveTypeName(context, imported.name);
            if (owner.isEmpty()) {
                owner = findBySimpleName(imported.typeName);
            }
            if (owner.isPresent()) {
                ConstantResult result = searchWithSupertypes(owner.get(), written);
                if (result.isResolved()) {
                    return result;
                }
            }
        }

        return new ConstantResult(STATE_UNRESOLVED, null);
    }

    private TypeInfo outerOf(TypeInfo info) {
        if (info == null || CsvUtil.HYPHEN.equals(info.outerTypeName)) {
            return null;
        }
        return byKey.get(info.filePath + "|" + info.outerTypeName);
    }

    /**
     * 型とその上位の型を、近い順に探索する。
     * 同じ距離の複数の型で見つかった場合は解決しない（曖昧）。
     * 解析対象外の型に当たったら、その経路は打ち切る。
     */
    private ConstantResult searchWithSupertypes(TypeInfo start, String name) {
        Set<String> visited = new HashSet<>();
        Deque<TypeInfo> current = new ArrayDeque<>();
        current.add(start);
        visited.add(start.key());

        while (!current.isEmpty()) {
            List<String> found = new ArrayList<>();
            Deque<TypeInfo> next = new ArrayDeque<>();

            for (TypeInfo info : current) {
                String literal = info.constants.get(name);
                if (literal != null) {
                    found.add(literal);
                }
                for (String superName : info.extendsNames) {
                    resolveTypeName(info, superName)
                            .filter(t -> visited.add(t.key()))
                            .ifPresent(next::add);
                }
                for (String interfaceName : info.implementsNames) {
                    resolveTypeName(info, interfaceName)
                            .filter(t -> visited.add(t.key()))
                            .ifPresent(next::add);
                }
            }

            if (found.size() > 1) {
                return new ConstantResult(STATE_UNRESOLVED, null); // 曖昧
            }
            if (found.size() == 1) {
                Optional<Long> value = Literals.parseIntegerLiteral(found.get(0));
                return value.map(v -> new ConstantResult(STATE_RESOLVED, v))
                        .orElseGet(() -> new ConstantResult(STATE_UNRESOLVED, null));
            }
            current = next;
        }
        return new ConstantResult(STATE_UNRESOLVED, null);
    }
}
