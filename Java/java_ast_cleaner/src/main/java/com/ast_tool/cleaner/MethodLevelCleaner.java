package com.ast_tool.cleaner;

import com.github.javaparser.StaticJavaParser;
import com.github.javaparser.ast.body.Parameter;
import com.github.javaparser.ast.expr.AnnotationExpr;
import com.github.javaparser.ast.stmt.CatchClause;
import com.github.javaparser.ast.stmt.ForEachStmt;
import com.github.javaparser.ast.stmt.ForStmt;
import com.github.javaparser.ast.stmt.Statement;
import com.github.javaparser.ast.stmt.TryStmt;
import com.github.javaparser.ast.type.Type;
import com.github.javaparser.ast.type.UnionType;

import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * MethodLevelCleaner
 * ast_method_level を引き継ぎ、トリミングと展開を行う。
 *
 * 出力する行は3種類（rowType で区別する）。
 * BASE : ASTの行1件につき1行。制御構造の種類・中身、修飾子の語彙ごとの列を持つ
 * ITEM : case の複数ラベル、マルチキャッチの型を展開した行
 * SLOT : arg1〜20 を1スロット1行に展開した行
 *
 * キー列（filePath・className・methodName・process1〜9・processContent）は変更しない。
 * 深さ・親子関係・兄弟の順序・制御構造のまとまりは、processN 列を使ってSQL側で処理する。
 */
public class MethodLevelCleaner {

    public static final String FILENAME = "method_level_cleaner.csv";

    private static final List<String> HEADER = buildHeader();

    private static List<String> buildHeader() {
        List<String> header = new ArrayList<>();
        header.add("n");
        header.add("rowType");
        header.add("rowKind");
        header.add("filePath");
        header.add("className");
        header.add("methodName");
        for (int i = 1; i <= 9; i++) {
            header.add("process" + i);
        }
        header.add("processContent");
        header.add("role");
        header.add("returnType");
        header.add("methodType");
        header.add("accessModifier");
        header.add("controlKind");
        header.add("controlText");
        header.add("controlText2");
        header.add("controlText3");
        header.add("catchTypeCount");
        header.add("mtStatic");
        header.add("mtAbstract");
        header.add("mtSynchronized");
        header.add("mtFinal");
        header.add("mtRecord");
        header.add("mtImplicit");
        header.add("amVisibility");
        header.add("amAbstract");
        header.add("amDefault");
        header.add("amNative");
        header.add("amStrictfp");
        header.add("unknownModifiers");
        header.add("itemKind");
        header.add("itemIndex");
        header.add("itemText");
        header.add("slotIndex");
        header.add("slotRaw");
        header.add("argName");
        header.add("argTypeRaw");
        header.add("argIsFinal");
        header.add("argIsVarArgs");
        header.add("argAnnotationsRaw");
        header.add("constName");
        header.add("constValue");
        header.add("constValueState");
        header.add("refKind");
        header.add("refName");
        header.add("enumConstName");
        return header;
    }

    private static final String H = CsvUtil.HYPHEN;

    public void write(Path outputDir, List<Map<String, String>> methodRows) throws Exception {
        List<List<String>> rows = new ArrayList<>();
        int n = 1;

        for (Map<String, String> row : methodRows) {
            RowKind kind = RowKind.of(row);

            Map<String, String> base = newRow(row, kind, "BASE");
            applyModifierColumns(base, row);
            if (kind == RowKind.STRUCTURE) {
                applyControlColumns(base, CsvUtil.get(row, "processContent", ""));
            }
            rows.add(toList(base, n++));

            // --- ITEM 行（case の複数ラベル、マルチキャッチ） ---
            if (kind == RowKind.STRUCTURE) {
                String controlKind = base.get("controlKind");
                if ("case".equals(controlKind)) {
                    List<String> labels = splitTopLevel(base.get("controlText"), ',');
                    int index = 1;
                    for (String label : labels) {
                        Map<String, String> item = newRow(row, kind, "ITEM");
                        applyModifierColumns(item, row);
                        item.put("controlKind", controlKind);
                        item.put("itemKind", "caseLabel");
                        item.put("itemIndex", String.valueOf(index++));
                        item.put("itemText", label);
                        rows.add(toList(item, n++));
                    }
                } else if ("catch".equals(controlKind)) {
                    List<String> types = catchTypes(CsvUtil.get(row, "processContent", ""));
                    int index = 1;
                    for (String type : types) {
                        Map<String, String> item = newRow(row, kind, "ITEM");
                        applyModifierColumns(item, row);
                        item.put("controlKind", controlKind);
                        item.put("itemKind", "catchType");
                        item.put("itemIndex", String.valueOf(index++));
                        item.put("itemText", type);
                        rows.add(toList(item, n++));
                    }
                }
            }

            // --- SLOT 行（arg1〜20 の展開） ---
            if (!kind.hasSlots()) {
                continue;
            }
            int page = CsvUtil.getInt(row, "process3", 0);
            int column = 0;
            for (int i = 1; i <= 20; i++) {
                String slotRaw = row.get("arg" + i);
                column = i;
                if (slotRaw == null || slotRaw.isEmpty() || H.equals(slotRaw)) {
                    continue;
                }
                Map<String, String> slot = newRow(row, kind, "SLOT");
                applyModifierColumns(slot, row);

                int slotIndex = (kind == RowKind.ARGUMENT) ? column : page * 20 + column;
                slot.put("slotIndex", String.valueOf(slotIndex));
                slot.put("slotRaw", slotRaw);

                switch (kind) {
                    case ARGUMENT:
                        applyArgumentSlot(slot, slotRaw);
                        break;
                    case CONST:
                        applyConstantSlot(slot, slotRaw);
                        break;
                    case TYPE:
                        applyTypeInfoSlot(slot, slotRaw);
                        break;
                    case ENUM:
                        slot.put("enumConstName", slotRaw);
                        break;
                    default:
                        break;
                }
                rows.add(toList(slot, n++));
            }
        }

        CsvUtil.write(outputDir.resolve(FILENAME), HEADER, rows);
    }

    // ===================================================================
    // 行の初期化
    // ===================================================================

    private Map<String, String> newRow(Map<String, String> source, RowKind kind, String rowType) {
        Map<String, String> row = new LinkedHashMap<>();
        for (String column : HEADER) {
            row.put(column, H);
        }
        row.put("rowType", rowType);
        row.put("rowKind", kind.label());
        row.put("filePath", CsvUtil.get(source, "filePath", H));
        row.put("className", CsvUtil.get(source, "className", H));
        row.put("methodName", CsvUtil.get(source, "methodName", H));
        for (int i = 1; i <= 9; i++) {
            row.put("process" + i, CsvUtil.get(source, "process" + i, "0"));
        }
        row.put("processContent", source.getOrDefault("processContent", ""));
        row.put("role", CsvUtil.get(source, "role", H));
        row.put("returnType", CsvUtil.get(source, "returnType", H));
        row.put("methodType", CsvUtil.get(source, "methodType", H));
        row.put("accessModifier", CsvUtil.get(source, "accessModifier", H));
        row.put("catchTypeCount", "-1");
        row.put("itemIndex", "-1");
        row.put("slotIndex", "-1");
        row.put("constValue", "-1");
        row.put("argIsFinal", "0");
        row.put("argIsVarArgs", "0");
        return row;
    }

    private List<String> toList(Map<String, String> row, int n) {
        row.put("n", String.valueOf(n));
        List<String> values = new ArrayList<>();
        for (String column : HEADER) {
            values.add(row.getOrDefault(column, H));
        }
        return values;
    }

    // ===================================================================
    // 修飾子の語彙ごとの列
    // ===================================================================

    private void applyModifierColumns(Map<String, String> row, Map<String, String> source) {
        String methodType = CsvUtil.get(source, "methodType", H);
        String accessModifier = CsvUtil.get(source, "accessModifier", H);

        row.put("mtStatic", hasToken(methodType, "\\+", "静的") ? "静的" : H);
        row.put("mtAbstract", hasToken(methodType, "\\+", "抽象") ? "抽象" : H);
        row.put("mtSynchronized", hasToken(methodType, "\\+", "synchronized") ? "synchronized" : H);
        row.put("mtFinal", hasToken(methodType, "\\+", "final") ? "final" : H);
        row.put("mtRecord", hasToken(methodType, "\\+", "record") ? "record" : H);
        row.put("mtImplicit", hasToken(methodType, "\\+", "暗黙") ? "暗黙" : H);

        String visibility = H;
        List<String> unknown = new ArrayList<>();
        String amAbstract = H;
        String amDefault = H;
        String amNative = H;
        String amStrictfp = H;

        if (!H.equals(accessModifier)) {
            for (String token : accessModifier.split("\\s+")) {
                if (token.isBlank()) {
                    continue;
                }
                switch (token) {
                    case "public":
                    case "protected":
                    case "private":
                        visibility = token;
                        break;
                    case "abstract":
                        amAbstract = token;
                        break;
                    case "default":
                        amDefault = token;
                        break;
                    case "native":
                        amNative = token;
                        break;
                    case "strictfp":
                        amStrictfp = token;
                        break;
                    case "static":
                    case "final":
                    case "synchronized":
                        // methodType 側と同じ事実のため、列は持たない
                        break;
                    default:
                        unknown.add(token);
                        break;
                }
            }
        }

        row.put("amVisibility", visibility);
        row.put("amAbstract", amAbstract);
        row.put("amDefault", amDefault);
        row.put("amNative", amNative);
        row.put("amStrictfp", amStrictfp);
        row.put("unknownModifiers", unknown.isEmpty() ? H : String.join(" ", unknown));
    }

    private boolean hasToken(String text, String separatorRegex, String word) {
        if (text == null || H.equals(text)) {
            return false;
        }
        for (String token : text.split(separatorRegex)) {
            if (token.trim().equals(word)) {
                return true;
            }
        }
        return false;
    }

    // ===================================================================
    // 構造行のトリミング
    // ===================================================================

    private void applyControlColumns(Map<String, String> row, String content) {
        String text = content.trim();

        if (text.equals("else")) {
            row.put("controlKind", "else");
            return;
        }
        if (text.equals("try")) {
            row.put("controlKind", "try");
            return;
        }
        if (text.equals("finally")) {
            row.put("controlKind", "finally");
            return;
        }
        if (text.equals("default:")) {
            row.put("controlKind", "default");
            return;
        }
        if (text.startsWith("case ")) {
            row.put("controlKind", "case");
            String inner = text.substring("case ".length());
            if (inner.endsWith(":")) {
                inner = inner.substring(0, inner.length() - 1);
            }
            row.put("controlText", inner.trim());
            return;
        }
        if (text.startsWith("catch (")) {
            row.put("controlKind", "catch");
            row.put("controlText", inside(text, "catch ("));
            row.put("catchTypeCount", String.valueOf(catchTypes(text).size()));
            return;
        }
        if (text.startsWith("do {} while (")) {
            row.put("controlKind", "do");
            row.put("controlText", inside(text, "do {} while ("));
            return;
        }
        if (text.startsWith("while (")) {
            row.put("controlKind", "while");
            row.put("controlText", inside(text, "while ("));
            return;
        }
        if (text.startsWith("else if (")) {
            row.put("controlKind", "else if");
            row.put("controlText", inside(text, "else if ("));
            return;
        }
        if (text.startsWith("if (")) {
            row.put("controlKind", "if");
            row.put("controlText", inside(text, "if ("));
            return;
        }
        if (text.startsWith("for (")) {
            applyForColumns(row, text);
            return;
        }

        row.put("controlKind", "unknown");
        row.put("controlText", text);
    }

    /**
     * for の2形式を構文解析で分解する。
     * 文字列リテラル・ラムダ・三項演算子が入り得るため、区切り文字での分割は行わない。
     */
    private void applyForColumns(Map<String, String> row, String text) {
        try {
            Statement statement = StaticJavaParser.parseStatement(text + " {}");
            if (statement.isForStmt()) {
                ForStmt forStmt = statement.asForStmt();
                List<String> initializations = new ArrayList<>();
                forStmt.getInitialization().forEach(e -> initializations.add(e.toString()));
                List<String> updates = new ArrayList<>();
                forStmt.getUpdate().forEach(e -> updates.add(e.toString()));

                row.put("controlKind", "for");
                row.put("controlText", initializations.isEmpty() ? H : String.join(", ", initializations));
                row.put("controlText2", forStmt.getCompare().map(Object::toString).orElse(H));
                row.put("controlText3", updates.isEmpty() ? H : String.join(", ", updates));
                return;
            }
            if (statement.isForEachStmt()) {
                ForEachStmt forEach = statement.asForEachStmt();
                row.put("controlKind", "foreach");
                row.put("controlText", forEach.getVariable().toString());
                row.put("controlText2", forEach.getIterable().toString());
                return;
            }
        } catch (Exception ignored) {
            // 解析に失敗した場合は、中身をそのまま残す
        }
        row.put("controlKind", "for");
        row.put("controlText", inside(text, "for ("));
    }

    /** catch の型を構文解析で取り出す（マルチキャッチに対応） */
    private List<String> catchTypes(String content) {
        List<String> types = new ArrayList<>();
        try {
            Statement statement = StaticJavaParser.parseStatement("try {} " + content.trim() + " {}");
            if (statement.isTryStmt()) {
                TryStmt tryStmt = statement.asTryStmt();
                for (CatchClause clause : tryStmt.getCatchClauses()) {
                    Type type = clause.getParameter().getType();
                    if (type instanceof UnionType) {
                        for (Type element : ((UnionType) type).getElements()) {
                            types.add(element.toString());
                        }
                    } else {
                        types.add(type.toString());
                    }
                }
            }
        } catch (Exception ignored) {
            String inner = inside(content.trim(), "catch (");
            if (!H.equals(inner)) {
                types.add(inner);
            }
        }
        return types;
    }

    private String inside(String text, String prefix) {
        if (!text.startsWith(prefix)) {
            return H;
        }
        String inner = text.substring(prefix.length());
        if (inner.endsWith(")")) {
            inner = inner.substring(0, inner.length() - 1);
        }
        inner = inner.trim();
        return inner.isEmpty() ? H : inner;
    }

    /** 括弧・引用符の内側を無視して区切る */
    private List<String> splitTopLevel(String text, char separator) {
        List<String> result = new ArrayList<>();
        if (text == null || H.equals(text)) {
            return result;
        }
        int depth = 0;
        boolean inString = false;
        boolean inChar = false;
        StringBuilder current = new StringBuilder();

        for (int i = 0; i < text.length(); i++) {
            char ch = text.charAt(i);
            if (inString) {
                current.append(ch);
                if (ch == '"' && (i == 0 || text.charAt(i - 1) != '\\')) {
                    inString = false;
                }
                continue;
            }
            if (inChar) {
                current.append(ch);
                if (ch == '\'' && (i == 0 || text.charAt(i - 1) != '\\')) {
                    inChar = false;
                }
                continue;
            }
            if (ch == '"') {
                inString = true;
                current.append(ch);
                continue;
            }
            if (ch == '\'') {
                inChar = true;
                current.append(ch);
                continue;
            }
            if (ch == '(' || ch == '[' || ch == '<' || ch == '{') {
                depth++;
            } else if (ch == ')' || ch == ']' || ch == '>' || ch == '}') {
                depth--;
            }
            if (ch == separator && depth == 0) {
                result.add(current.toString().trim());
                current.setLength(0);
                continue;
            }
            current.append(ch);
        }
        if (current.length() > 0) {
            result.add(current.toString().trim());
        }
        return result;
    }

    // ===================================================================
    // スロットのトリミング
    // ===================================================================

    private void applyArgumentSlot(Map<String, String> row, String slotRaw) {
        try {
            Parameter parameter = StaticJavaParser.parseParameter(slotRaw);
            row.put("argName", parameter.getNameAsString());
            row.put("argTypeRaw", parameter.getType().toString());
            row.put("argIsFinal", parameter.isFinal() ? "1" : "0");
            row.put("argIsVarArgs", parameter.isVarArgs() ? "1" : "0");

            List<String> annotations = new ArrayList<>();
            for (AnnotationExpr annotation : parameter.getAnnotations()) {
                annotations.add(annotation.toString());
            }
            row.put("argAnnotationsRaw", annotations.isEmpty() ? H : String.join(" ", annotations));
        } catch (Exception e) {
            row.put("argName", H);
            row.put("argTypeRaw", H);
            row.put("argAnnotationsRaw", H);
            row.put("constValueState", "PARSE_ERROR");
        }
    }

    private void applyConstantSlot(Map<String, String> row, String slotRaw) {
        int eq = slotRaw.indexOf('=');
        if (eq < 0) {
            row.put("constName", H);
            row.put("constValueState", TypeIndex.STATE_UNRESOLVED);
            return;
        }
        String name = slotRaw.substring(0, eq).trim();
        String literal = slotRaw.substring(eq + 1).trim();
        row.put("constName", name);
        Literals.parseIntegerLiteral(literal).ifPresentOrElse(
                value -> {
                    row.put("constValue", String.valueOf(value));
                    row.put("constValueState", TypeIndex.STATE_RESOLVED);
                },
                () -> row.put("constValueState", TypeIndex.STATE_UNRESOLVED));
    }

    private void applyTypeInfoSlot(Map<String, String> row, String slotRaw) {
        int space = slotRaw.indexOf(' ');
        if (space < 0) {
            row.put("refKind", slotRaw.trim());
            row.put("refName", H);
            return;
        }
        row.put("refKind", slotRaw.substring(0, space).trim());
        row.put("refName", slotRaw.substring(space + 1).trim());
    }
}
