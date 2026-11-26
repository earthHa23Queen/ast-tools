package com.ast_tool.cleaner;

import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;
import java.util.Map;

/**
 * JavaAstCleaner
 * ASTツールの3CSVを読み込み、Cleanerの5CSVを出力する。
 *
 * 出力（SQLiteはこの5種類だけを取り込む）
 * ・source_file_level_cleaner.csv
 * ・method_level_cleaner.csv
 * ・field_level_cleaner.csv
 * ・type_level_cleaner.csv
 * ・object_level_cleaner.csv
 *
 * 旧版の7CSV（importlist_data / enum_data / args_data / field_data /
 * dto_data / return_data / object_data）は廃止した。
 */
public class JavaAstCleaner {

    private final CleanerConfig config;

    public JavaAstCleaner(CleanerConfig config) {
        this.config = config;
    }

    public boolean execute() throws Exception {
        Path outputDir = Paths.get(config.outputDir);

        List<Map<String, String>> sourceRows = CsvUtil.read(Paths.get(config.sourceFileCsv));
        List<Map<String, String>> methodRows = CsvUtil.read(Paths.get(config.methodCsv));
        List<Map<String, String>> fieldRows = CsvUtil.read(Paths.get(config.fieldCsv));

        LangModels models = LangModels.load(Paths.get(config.langDataModelsCsv), config.language);
        AnnotationConfig annotationConfig = AnnotationConfig.load(config.annotationConfigJson);

        // 同じファイルに同名のクラスがある場合だけ、className を「外側.内側」に修飾する（AST の CSV は変更しない）
        ClassIdentity.qualify(sourceRows, methodRows, fieldRows);

        // 型の索引（型名の特定・定数参照の解決に使う）
        TypeIndex typeIndex = TypeIndex.build(sourceRows, methodRows, annotationConfig);

        // 1. source_file_level_cleaner
        new SourceFileCleaner().write(outputDir, sourceRows);

        // 2. method_level_cleaner
        new MethodLevelCleaner().write(outputDir, methodRows);

        // 3. field_level_cleaner（型の木を object 側へ登録しながら出力する）
        ObjectLevelCleaner objectCleaner = new ObjectLevelCleaner(models, typeIndex);
        new FieldLevelCleaner(annotationConfig, typeIndex, objectCleaner)
                .write(outputDir, methodRows, fieldRows);

        // 4. 戻り値の型の木を登録する
        registerReturnTypes(methodRows, objectCleaner);

        // 5. type_level_cleaner / object_level_cleaner
        new TypeLevelCleaner(typeIndex).write(outputDir);
        objectCleaner.write(outputDir);

        return true;
    }

    /**
     * 戻り値の型の木を登録する。
     * コンストラクタ（returnType="-"）と特殊行は対象外。
     */
    private void registerReturnTypes(List<Map<String, String>> methodRows, ObjectLevelCleaner objectCleaner) {
        for (Map<String, String> row : methodRows) {
            if (RowKind.of(row) != RowKind.ARGUMENT) {
                continue;
            }
            String returnType = CsvUtil.get(row, "returnType", CsvUtil.HYPHEN);
            if (CsvUtil.HYPHEN.equals(returnType)) {
                continue;
            }
            ObjectLevelCleaner.Owner owner = new ObjectLevelCleaner.Owner(
                    CsvUtil.get(row, "filePath", CsvUtil.HYPHEN),
                    CsvUtil.get(row, "className", CsvUtil.HYPHEN),
                    CsvUtil.get(row, "methodName", CsvUtil.HYPHEN),
                    CsvUtil.get(row, "process1", "-1"),
                    "return", "return", -1, false);
            objectCleaner.register(owner, returnType);
        }
    }
}
