package com.ast_tool.cleaner;

import java.util.Map;

/**
 * RowKind
 * ast_method_level の行種別。
 * processContent と process2 の組み合わせで判別する。
 *
 * 引数行 : processContent="引数" / process2=0
 * 構造行 : 制御構造のテキスト / process2>=1
 * enum行 : processContent="enum" / process2=-1
 * 定数行 : processContent="const" / process2=-2
 * 型情報行: processContent="type" / process2=-3
 * 空ファイル行: processContent="" / process1=0
 */
public enum RowKind {

    ARGUMENT("argument"),
    STRUCTURE("structure"),
    ENUM("enum"),
    CONST("const"),
    TYPE("type"),
    EMPTY_FILE("emptyFile");

    private final String label;

    RowKind(String label) {
        this.label = label;
    }

    public String label() {
        return label;
    }

    public static RowKind of(Map<String, String> row) {
        String content = row.getOrDefault("processContent", "");
        if (content.isEmpty()) {
            return EMPTY_FILE;
        }
        switch (content) {
            case "引数":
                return ARGUMENT;
            case "enum":
                return ENUM;
            case "const":
                return CONST;
            case "type":
                return TYPE;
            default:
                return STRUCTURE;
        }
    }

    /** arg列を展開する行かどうか */
    public boolean hasSlots() {
        return this == ARGUMENT || this == ENUM || this == CONST || this == TYPE;
    }
}
