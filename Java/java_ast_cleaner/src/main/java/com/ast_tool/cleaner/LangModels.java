package com.ast_tool.cleaner;

import java.io.IOException;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * LangModels
 * lang_data_models.csv から、対象言語のデータモデル対応表を読み込む。
 * 型の文字列（int、String、List など）から convModel への対応のみを扱う。
 */
public final class LangModels {

    private final Map<String, String> convModelByDataModel = new HashMap<>();

    private LangModels() {
    }

    public static LangModels load(Path path, String language) throws IOException {
        LangModels models = new LangModels();
        List<Map<String, String>> rows = CsvUtil.read(path);
        for (Map<String, String> row : rows) {
            String lang = CsvUtil.get(row, "language", "");
            if (!lang.equalsIgnoreCase(language)) {
                continue;
            }
            String dataModel = CsvUtil.get(row, "data_model", "");
            String convModel = CsvUtil.get(row, "conv_model", "");
            if (!dataModel.isEmpty() && !convModel.isEmpty()) {
                models.convModelByDataModel.put(dataModel, convModel);
            }
        }
        return models;
    }

    /** 型の文字列に対応する convModel。対応が無ければ empty 相当の null を返す。 */
    public String convModelOf(String dataModel) {
        return convModelByDataModel.get(dataModel);
    }

    public boolean contains(String dataModel) {
        return convModelByDataModel.containsKey(dataModel);
    }
}
