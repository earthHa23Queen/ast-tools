package com.ast_tool.cleaner;

import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * SourceFileCleaner
 * ast_source_file_level を引き継ぎ、importList を第一正規形にする。
 *
 * ・ファイル行（className="-"）の importList を " / " で分割し、1要素1行にする。
 * ・import が無いファイル、およびクラス行からは import の行を出力しない。
 * ・クラス行は、件数の列をそのまま引き継ぐ（import の列は埋め草）。
 */
public class SourceFileCleaner {

    public static final String FILENAME = "source_file_level_cleaner.csv";

    private static final List<String> HEADER = List.of(
            "n", "appName", "fileName", "directoryPath", "filePath", "className",
            "lineCount", "methodCount", "variableCount", "constantCount",
            "importIndex", "importRaw", "importName", "isStatic", "isWildcard",
            "importTypeName", "importMemberName");

    public void write(Path outputDir, List<Map<String, String>> sourceRows) throws Exception {
        List<List<String>> rows = new ArrayList<>();
        int n = 1;

        for (Map<String, String> row : sourceRows) {
            String appName = CsvUtil.get(row, "appName", CsvUtil.HYPHEN);
            String fileName = CsvUtil.get(row, "fileName", CsvUtil.HYPHEN);
            String directoryPath = CsvUtil.get(row, "directoryPath", CsvUtil.HYPHEN);
            String filePath = TypeIndex.filePathOf(row);
            String className = CsvUtil.get(row, "className", CsvUtil.HYPHEN);
            String lineCount = CsvUtil.get(row, "lineCount", "-1");
            String methodCount = CsvUtil.get(row, "methodCount", "0");
            String variableCount = CsvUtil.get(row, "variableCount", "0");
            String constantCount = CsvUtil.get(row, "constantCount", "0");
            String importList = CsvUtil.get(row, "importList", CsvUtil.HYPHEN);

            boolean isFileRow = CsvUtil.HYPHEN.equals(className);
            List<ImportInfo> imports = new ArrayList<>();
            if (isFileRow && !CsvUtil.HYPHEN.equals(importList)) {
                for (String raw : importList.split(" / ")) {
                    if (!raw.isBlank()) {
                        imports.add(ImportInfo.parse(raw));
                    }
                }
            }

            if (imports.isEmpty()) {
                rows.add(List.of(
                        String.valueOf(n++), appName, fileName, directoryPath, filePath, className,
                        lineCount, methodCount, variableCount, constantCount,
                        "-1", CsvUtil.HYPHEN, CsvUtil.HYPHEN, "0", "0",
                        CsvUtil.HYPHEN, CsvUtil.HYPHEN));
                continue;
            }

            int importIndex = 1;
            for (ImportInfo info : imports) {
                rows.add(List.of(
                        String.valueOf(n++), appName, fileName, directoryPath, filePath, className,
                        lineCount, methodCount, variableCount, constantCount,
                        String.valueOf(importIndex++), info.raw, info.name,
                        info.isStatic ? "1" : "0", info.isWildcard ? "1" : "0",
                        info.typeName, info.memberName));
            }
        }

        CsvUtil.write(outputDir.resolve(FILENAME), HEADER, rows);
    }
}
