package com.ast_tool.cleaner;

import com.github.javaparser.StaticJavaParser;
import com.github.javaparser.ast.NodeList;
import com.github.javaparser.ast.type.ArrayType;
import com.github.javaparser.ast.type.ClassOrInterfaceType;
import com.github.javaparser.ast.type.Type;
import com.github.javaparser.ast.type.WildcardType;

import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * ObjectLevelCleaner
 * 型の式（List&lt;Map&lt;String, Object&gt;&gt; など）を木に展開する。
 *
 * SQLが比較と結合だけで扱えるよう、木の参照・位置・型の状態をすべて列として持たせる。
 * 型変数（T など）は UNRESOLVED とし、推測で解決しない。
 *
 * 【今回の変更】
 * ・解析対象内の型は、同じファイル → import → 同じパッケージ → 単純名が一意、の順で特定する
 *   （TypeIndex.resolveTypeName）。従来の「単純名が一意なときだけ」では、同名の型
 *   （Builder など）が解析対象内なのに UNRESOLVED になっていた。
 * ・修飾付きの型（Map.Entry など）は、単純名だけで別の型に当てはめない（TypeIndex.resolveQualified）。
 * ・UNRESOLVED の理由を unresolvedReason 列で区別する（typeState の値は変えない。
 *   SQL側が typeState = 'UNRESOLVED' で生成可否を判定しているため）。
 *     TYPE_VARIABLE … ASTが出力した型パラメータに一致（T、E など）
 *     WILDCARD      … ワイルドカード（?）
 *     UNKNOWN_TYPE  … 上記以外の、特定できない型
 */
public class ObjectLevelCleaner {

    public static final String FILENAME = "object_level_cleaner.csv";

    private static final List<String> HEADER = List.of(
            "n", "rootId", "nodeId", "parentNodeId", "depth",
            "filePath", "className", "methodName", "process1",
            "ownerKind", "ownerName", "argIndex",
            "position", "positionIndex",
            "rawType", "baseType", "typeSimpleName", "typeFqn",
            "convModel", "typeState",
            "isArray", "arrayDepth", "isVarArgs", "wildcardKind", "typeUseAnnotationsRaw",
            "unresolvedReason");

    private final LangModels models;
    private final TypeIndex typeIndex;
    private final List<List<String>> rows = new ArrayList<>();

    private int nextRootId = 1;
    private int nextNodeId = 1;

    // register 中の所有者の文脈（型の名前解決と型変数の判定に使う）
    private TypeIndex.TypeInfo currentContext;
    private int currentProcess1 = -1;

    public ObjectLevelCleaner(LangModels models, TypeIndex typeIndex) {
        this.models = models;
        this.typeIndex = typeIndex;
    }

    /** 所有者の情報 */
    public static class Owner {
        public final String filePath;
        public final String className;
        public final String methodName;
        public final String process1;
        public final String ownerKind; // field / parameter / return
        public final String ownerName;
        public final int argIndex;
        public final boolean isVarArgs;

        public Owner(String filePath, String className, String methodName, String process1,
                String ownerKind, String ownerName, int argIndex, boolean isVarArgs) {
            this.filePath = filePath;
            this.className = className;
            this.methodName = methodName;
            this.process1 = process1;
            this.ownerKind = ownerKind;
            this.ownerName = ownerName;
            this.argIndex = argIndex;
            this.isVarArgs = isVarArgs;
        }
    }

    /**
     * 型の式を木として登録し、rootId を返す。
     * 解析できない場合は PARSE_ERROR のノードを1件だけ作る。
     */
    public int register(Owner owner, String rawType) {
        if (rawType == null || rawType.isBlank() || CsvUtil.HYPHEN.equals(rawType)) {
            return -1;
        }
        int rootId = nextRootId++;
        currentContext = typeIndex.find(owner.filePath, owner.className);
        try {
            currentProcess1 = Integer.parseInt(owner.process1.trim());
        } catch (NumberFormatException e) {
            currentProcess1 = -1;
        }
        try {
            Type type = StaticJavaParser.parseType(rawType);
            addNode(owner, rootId, -1, 0, "ROOT", 1, type, owner.isVarArgs);
        } catch (Exception e) {
            addErrorNode(owner, rootId, rawType);
        }
        return rootId;
    }

    private void addNode(Owner owner, int rootId, int parentNodeId, int depth,
            String position, int positionIndex, Type type, boolean varArgs) {

        int nodeId = nextNodeId++;

        String rawType = type.toString();
        String baseType = baseTypeOf(type);
        String simpleName = simpleNameOf(type);
        String wildcardKind = CsvUtil.HYPHEN;

        if (type instanceof WildcardType) {
            WildcardType wildcard = (WildcardType) type;
            if (wildcard.getExtendedType().isPresent()) {
                wildcardKind = "extends";
            } else if (wildcard.getSuperType().isPresent()) {
                wildcardKind = "super";
            }
        }

        boolean isArray = type instanceof ArrayType;
        int arrayDepth = 0;
        Type probe = type;
        while (probe instanceof ArrayType) {
            arrayDepth++;
            probe = ((ArrayType) probe).getComponentType();
        }

        // --- convModel と typeState ---
        String convModel;
        String typeState;
        String typeFqn = CsvUtil.HYPHEN;
        String unresolvedReason = CsvUtil.HYPHEN;

        ClassOrInterfaceType classType = type instanceof ClassOrInterfaceType ? (ClassOrInterfaceType) type : null;
        boolean hasScope = classType != null && classType.getScope().isPresent();
        String scopeText = hasScope ? classType.getScope().get().getNameWithScope() : "";
        String writtenName = hasScope ? scopeText + "." + simpleName : simpleName;

        if (type.isVoidType()) {
            convModel = "VOID";
            typeState = "RESOLVED";
        } else if (type instanceof WildcardType) {
            convModel = "OBJECT";
            typeState = "UNRESOLVED";
            unresolvedReason = "WILDCARD";
        } else if (isArray) {
            convModel = orDefault(models.convModelOf("[]"), "COLLECTION");
            typeState = "RESOLVED";
        } else if (classType != null && !hasScope && classType.getTypeArguments().isEmpty()
                && typeIndex.isTypeVariable(currentContext, currentProcess1, simpleName)) {
            // ASTが出力した型パラメータに一致する名前。lang_data_models の型名より優先する（型変数は同名の型より優先して参照されるため）
            convModel = "OBJECT";
            typeState = "UNRESOLVED";
            unresolvedReason = "TYPE_VARIABLE";
        } else if (models.contains(writtenName)) {
            convModel = models.convModelOf(writtenName);
            typeState = "RESOLVED";
        } else if ((!hasScope || isPackageScope(scopeText)) && models.contains(baseType)) {
            // 修飾がパッケージ（java.util.List）の場合のみ、単純名で対応表を引く。
            // 型の入れ子（Map.Entry）は、外側の型の単純名で別の型に当てはめない。
            convModel = models.convModelOf(baseType);
            typeState = "RESOLVED";
        } else {
            Optional<TypeIndex.TypeInfo> projectType = hasScope
                    ? typeIndex.resolveQualified(currentContext, scopeText, simpleName)
                    : typeIndex.resolveTypeName(currentContext, simpleName);
            if (projectType.isPresent()) {
                typeFqn = projectType.get().fqn;
                convModel = "ENUM".equals(projectType.get().typeKind) ? "ENUM" : "OBJECT";
                typeState = "PROJECT_TYPE";
            } else {
                convModel = "OBJECT";
                typeState = "UNRESOLVED";
                unresolvedReason = "UNKNOWN_TYPE";
            }
        }

        String typeUseAnnotations = CsvUtil.HYPHEN;
        if (!type.getAnnotations().isEmpty()) {
            List<String> texts = new ArrayList<>();
            type.getAnnotations().forEach(a -> texts.add(a.toString()));
            typeUseAnnotations = String.join(" ", texts);
        }

        rows.add(List.of(
                String.valueOf(rows.size() + 1),
                String.valueOf(rootId), String.valueOf(nodeId), String.valueOf(parentNodeId), String.valueOf(depth),
                owner.filePath, owner.className, owner.methodName, owner.process1,
                owner.ownerKind, owner.ownerName, String.valueOf(owner.argIndex),
                position, String.valueOf(positionIndex),
                rawType, baseType, simpleName, typeFqn,
                convModel, typeState,
                isArray ? "1" : "0", String.valueOf(arrayDepth),
                varArgs ? "1" : "0", wildcardKind, typeUseAnnotations,
                unresolvedReason));

        // --- 子ノード ---
        if (type instanceof ArrayType) {
            addNode(owner, rootId, nodeId, depth + 1, "ELEMENT", 1,
                    ((ArrayType) type).getComponentType(), false);
            return;
        }
        if (varArgs) {
            // 可変長引数は、根をコレクションとして扱い、要素のノードを持たせる
            addNode(owner, rootId, nodeId, depth + 1, "ELEMENT", 1, type, false);
            return;
        }
        if (type instanceof WildcardType) {
            WildcardType wildcard = (WildcardType) type;
            Optional<com.github.javaparser.ast.type.ReferenceType> bound =
                    wildcard.getExtendedType().isPresent() ? wildcard.getExtendedType() : wildcard.getSuperType();
            bound.ifPresent(b -> addNode(owner, rootId, nodeId, depth + 1, "TYPE_ARG", 1, b, false));
            return;
        }
        if (classType != null) {
            if (classType.getTypeArguments().isEmpty()) {
                return;
            }
            NodeList<Type> arguments = classType.getTypeArguments().get();
            boolean isMap = "MAP".equals(models.convModelOf(baseType));
            for (int i = 0; i < arguments.size(); i++) {
                String position2;
                if (isMap && i == 0) {
                    position2 = "KEY";
                } else if (isMap && i == 1) {
                    position2 = "VALUE";
                } else {
                    position2 = "TYPE_ARG";
                }
                addNode(owner, rootId, nodeId, depth + 1, position2, i + 1, arguments.get(i), false);
            }
        }
    }

    private void addErrorNode(Owner owner, int rootId, String rawType) {
        int nodeId = nextNodeId++;
        rows.add(List.of(
                String.valueOf(rows.size() + 1),
                String.valueOf(rootId), String.valueOf(nodeId), "-1", "0",
                owner.filePath, owner.className, owner.methodName, owner.process1,
                owner.ownerKind, owner.ownerName, String.valueOf(owner.argIndex),
                "ROOT", "1",
                rawType, CsvUtil.HYPHEN, CsvUtil.HYPHEN, CsvUtil.HYPHEN,
                "OBJECT", "PARSE_ERROR",
                "0", "0", "0", CsvUtil.HYPHEN, CsvUtil.HYPHEN,
                CsvUtil.HYPHEN));
    }

    /** 修飾がパッケージ名かどうか（Java の命名規則: パッケージは小文字で始まる） */
    private boolean isPackageScope(String scopeText) {
        return !scopeText.isEmpty() && Character.isLowerCase(scopeText.charAt(0));
    }

    private String baseTypeOf(Type type) {
        if (type instanceof ArrayType) {
            return "[]";
        }
        if (type.isPrimitiveType()) {
            return type.asPrimitiveType().asString();
        }
        if (type.isVoidType()) {
            return "void";
        }
        if (type instanceof ClassOrInterfaceType) {
            return ((ClassOrInterfaceType) type).getNameAsString();
        }
        return type.toString();
    }

    private String simpleNameOf(Type type) {
        if (type instanceof ClassOrInterfaceType) {
            return ((ClassOrInterfaceType) type).getNameAsString();
        }
        return baseTypeOf(type);
    }

    private String orDefault(String value, String defaultValue) {
        return value == null ? defaultValue : value;
    }

    public void write(Path outputDir) throws Exception {
        CsvUtil.write(outputDir.resolve(FILENAME), HEADER, rows);
    }
}
