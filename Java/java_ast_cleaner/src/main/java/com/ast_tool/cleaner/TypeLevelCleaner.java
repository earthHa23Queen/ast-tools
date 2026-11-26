package com.ast_tool.cleaner;

import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * TypeLevelCleaner
 * 型情報行から組み立てた型の索引を、型単位のCSVとして出力する。
 *
 * 継承関係は1件1行で展開する。関係が無い型は、refKind="-" の1行を出力する。
 * 参照先が解析対象内であれば、refFqn に完全修飾名を入れる（SQL側で等号結合できる）。
 */
public class TypeLevelCleaner {

    public static final String FILENAME = "type_level_cleaner.csv";

    private static final String H = CsvUtil.HYPHEN;

    private static final List<String> HEADER = List.of(
            "n", "filePath", "typeName", "packageName", "outerTypeName", "fqn", "typeKind",
            "refKind", "refIndex", "refName", "refFqn", "constantCount");

    private final TypeIndex typeIndex;

    public TypeLevelCleaner(TypeIndex typeIndex) {
        this.typeIndex = typeIndex;
    }

    public void write(Path outputDir) throws Exception {
        List<List<String>> rows = new ArrayList<>();
        int n = 1;

        for (TypeIndex.TypeInfo info : typeIndex.types()) {
            String constantCount = String.valueOf(info.constants.size());

            if (info.extendsNames.isEmpty() && info.implementsNames.isEmpty()) {
                rows.add(List.of(String.valueOf(n++), info.filePath, info.typeName,
                        info.packageName, info.outerTypeName, info.fqn, info.typeKind,
                        H, "-1", H, H, constantCount));
                continue;
            }

            int index = 1;
            for (String name : info.extendsNames) {
                rows.add(List.of(String.valueOf(n++), info.filePath, info.typeName,
                        info.packageName, info.outerTypeName, info.fqn, info.typeKind,
                        "extends", String.valueOf(index++), name, resolvedFqn(info, name), constantCount));
            }
            index = 1;
            for (String name : info.implementsNames) {
                rows.add(List.of(String.valueOf(n++), info.filePath, info.typeName,
                        info.packageName, info.outerTypeName, info.fqn, info.typeKind,
                        "implements", String.valueOf(index++), name, resolvedFqn(info, name), constantCount));
            }
        }

        CsvUtil.write(outputDir.resolve(FILENAME), HEADER, rows);
    }

    private String resolvedFqn(TypeIndex.TypeInfo context, String written) {
        Optional<TypeIndex.TypeInfo> resolved = typeIndex.resolveTypeName(context, written);
        return resolved.map(info -> info.fqn).orElse(H);
    }
}
