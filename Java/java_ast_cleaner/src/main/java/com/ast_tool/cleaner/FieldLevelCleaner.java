package com.ast_tool.cleaner;

import com.github.javaparser.StaticJavaParser;
import com.github.javaparser.ast.body.Parameter;
import com.github.javaparser.ast.expr.Expression;

import java.nio.file.Path;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;

/**
 * FieldLevelCleaner
 * フィールド・引数の値について、アノテーションを構文解析し、
 * config に従って言語非依存のスロットへ入れる。
 *
 * ・フィールドは ast_field_level の field 行から作る。
 * ・引数は ast_method_level の引数行の arg 列から作る（process1 と argIndex を持つため、
 * オーバーロードでも取り違えない）。ast_field_level の parameter 行は使わない。
 * ・ASTツールの解釈列（validationMin / validationMax / nullable）は、ここで置き換える。
 * ・確定できない境界値は、lang_data_models の値で代替せず、状態列で示す。
 * ・ast_field_level の isStatic・accessModifier を、そのまま末尾の列へ引き継ぐ（引数は 0 / -）。
 *   static フィールド（定数など）は、テスト対象の入力ではないため、型の木（object_level）へ登録しない
 *   （objectRootId = -1）。行そのものは残し、isStatic = 1 で区別できるようにする。
 */
public class FieldLevelCleaner {

    public static final String FILENAME = "field_level_cleaner.csv";

    private static final String H = CsvUtil.HYPHEN;
    private static final String NULL_VALUE = ""; // SQLite側でNULLとして扱う

    private static final List<String> HEADER = List.of(
            "n", "filePath", "className", "methodName", "process1", "argIndex",
            "fieldKind", "fieldName", "fieldType", "isFinal", "isVarArgs",
            "rawAnnotations", "annotationState",
            "VALUE_MIN_INT", "VALUE_MIN_DEC", "VALUE_MIN_STATE", "VALUE_MIN_SOURCE", "VALUE_MIN_INCLUSIVE",
            "VALUE_MAX_INT", "VALUE_MAX_DEC", "VALUE_MAX_STATE", "VALUE_MAX_SOURCE", "VALUE_MAX_INCLUSIVE",
            "LENGTH_MIN", "LENGTH_MAX", "LENGTH_STATE", "LENGTH_SOURCE",
            "SIZE_MIN", "SIZE_MAX", "SIZE_STATE", "SIZE_SOURCE",
            "DIGITS_INTEGER", "DIGITS_FRACTION", "DIGITS_STATE", "DIGITS_SOURCE",
            "NULL_RULE", "NULL_RULE_SOURCE",
            "HAS_GROUPS", "GROUPS_VALUE",
            "BIND_REQUIRED", "BIND_DEFAULT_VALUE",
            "objectRootId", "isStatic", "accessModifier");

    private final AnnotationConfig config;
    private final TypeIndex typeIndex;
    private final ObjectLevelCleaner objectCleaner;

    public FieldLevelCleaner(AnnotationConfig config, TypeIndex typeIndex, ObjectLevelCleaner objectCleaner) {
        this.config = config;
        this.typeIndex = typeIndex;
        this.objectCleaner = objectCleaner;
    }

    /** スロット1件分の値 */
    private static class SlotValue {
        Long intValue;
        String decValue;
        String state = TypeIndex.STATE_NONE;
        String source = H;
        String inclusive = H;
    }

    public void write(Path outputDir, List<Map<String, String>> methodRows,
            List<Map<String, String>> fieldRows) throws Exception {

        List<List<String>> rows = new ArrayList<>();
        int n = 1;

        // --- フィールド ---
        for (Map<String, String> row : fieldRows) {
            if (!"field".equals(CsvUtil.get(row, "fieldKind", ""))) {
                continue;
            }
            String filePath = CsvUtil.get(row, "filePath", H);
            String className = CsvUtil.get(row, "className", H);
            String fieldName = CsvUtil.get(row, "fieldName", H);
            String fieldType = CsvUtil.get(row, "fieldType", H);
            String rawAnnotations = CsvUtil.get(row, "rawAnnotations", H);
            // 古いASTツールの出力（列なし）でも動くよう、既定値を持たせる
            String isStatic = CsvUtil.get(row, "isStatic", "0");
            String accessModifier = CsvUtil.get(row, "accessModifier", H);

            AnnotationParser.Result parsed = AnnotationParser.parse(rawAnnotations);
            TypeIndex.TypeInfo context = typeIndex.find(filePath, className);

            ObjectLevelCleaner.Owner owner = new ObjectLevelCleaner.Owner(
                    filePath, className, H, "-1", "field", fieldName, -1, false);
            // static フィールドは型の木を作らない（入力の候補にも、依存先にもならないため）
            int rootId = "1".equals(isStatic) ? -1 : objectCleaner.register(owner, fieldType);

            rows.add(buildRow(n++, filePath, className, H, "-1", "-1", "field",
                    fieldName, fieldType, CsvUtil.get(row, "isFinal", "0"), "0",
                    rawAnnotations, parsed, context, rootId, isStatic, accessModifier));
        }

        // --- 引数（引数行の arg 列から作る） ---
        for (Map<String, String> row : methodRows) {
            if (RowKind.of(row) != RowKind.ARGUMENT) {
                continue;
            }
            String filePath = CsvUtil.get(row, "filePath", H);
            String className = CsvUtil.get(row, "className", H);
            String methodName = CsvUtil.get(row, "methodName", H);
            String process1 = CsvUtil.get(row, "process1", "-1");
            TypeIndex.TypeInfo context = typeIndex.find(filePath, className);

            for (int i = 1; i <= 20; i++) {
                String slotRaw = row.get("arg" + i);
                if (slotRaw == null || slotRaw.isEmpty() || H.equals(slotRaw)) {
                    continue;
                }
                String argName = H;
                String argType = H;
                String isFinal = "0";
                String isVarArgs = "0";
                String rawAnnotations = H;
                List<AnnotationParser.Parsed> annotations = new ArrayList<>();
                boolean parseError = false;

                try {
                    Parameter parameter = StaticJavaParser.parseParameter(slotRaw);
                    argName = parameter.getNameAsString();
                    argType = parameter.getType().toString();
                    isFinal = parameter.isFinal() ? "1" : "0";
                    isVarArgs = parameter.isVarArgs() ? "1" : "0";
                    annotations = AnnotationParser.fromAnnotations(parameter.getAnnotations());
                    if (!parameter.getAnnotations().isEmpty()) {
                        List<String> texts = new ArrayList<>();
                        parameter.getAnnotations().forEach(a -> texts.add(a.toString()));
                        rawAnnotations = String.join(" ", texts);
                    }
                } catch (Exception e) {
                    parseError = true;
                    argType = slotRaw;
                }

                ObjectLevelCleaner.Owner owner = new ObjectLevelCleaner.Owner(
                        filePath, className, methodName, process1, "parameter", argName, i,
                        "1".equals(isVarArgs));
                int rootId = parseError ? -1 : objectCleaner.register(owner, argType);

                AnnotationParser.Result parsed = new AnnotationParser.Result(annotations, parseError);
                rows.add(buildRow(n++, filePath, className, methodName, process1, String.valueOf(i),
                        "parameter", argName, argType, isFinal, isVarArgs,
                        rawAnnotations, parsed, context, rootId, "0", H));
            }
        }

        CsvUtil.write(outputDir.resolve(FILENAME), HEADER, rows);
    }

    // ===================================================================
    // 1行の組み立て
    // ===================================================================

    private List<String> buildRow(
            int n, String filePath, String className, String methodName, String process1, String argIndex,
            String fieldKind, String fieldName, String fieldType, String isFinal, String isVarArgs,
            String rawAnnotations, AnnotationParser.Result parsed, TypeIndex.TypeInfo context, int rootId,
            String isStatic, String accessModifier) {

        Map<String, SlotValue> slots = new LinkedHashMap<>();
        String nullRule = H;
        String nullRuleSource = H;
        boolean hasGroups = false;
        String groupsValue = H;
        String bindRequired = H;
        String bindDefaultValue = H;

        for (AnnotationParser.Parsed annotation : parsed.annotations) {
            String simpleName = annotation.simpleName;
            String fqn = resolveFqn(annotation, context);

            boolean annotationHasGroups = annotation.attributes.containsKey("groups");
            if (annotationHasGroups) {
                hasGroups = true;
                groupsValue = AnnotationParser.trimValue(annotation.attributes.get("groups"));
            }

            // --- null 可否 ---
            String rule = config.nullRuleFor(simpleName, fqn);
            if (rule != null && !annotationHasGroups && priorityOfNullRule(rule) > priorityOfNullRule(nullRule)) {
                nullRule = rule;
                nullRuleSource = simpleName;
            }

            // --- バインディング情報 ---
            for (AnnotationConfig.AttributeMapping mapping : config.bindingsFor(simpleName, fqn)) {
                Expression value = annotation.attributes.get(mapping.attribute);
                if (value == null) {
                    continue;
                }
                String trimmed = AnnotationParser.trimValue(value);
                if ("BIND_REQUIRED".equals(mapping.column)) {
                    bindRequired = trimmed;
                } else if ("BIND_DEFAULT_VALUE".equals(mapping.column)) {
                    bindDefaultValue = trimmed;
                }
            }

            // --- 境界値のスロット ---
            String inclusiveAttribute = config.inclusiveAttributeFor(simpleName, fqn);
            String inclusiveValue = H;
            if (inclusiveAttribute != null && annotation.attributes.containsKey(inclusiveAttribute)) {
                String trimmed = AnnotationParser.trimValue(annotation.attributes.get(inclusiveAttribute));
                inclusiveValue = "true".equalsIgnoreCase(trimmed) ? "1" : "0";
            }

            for (AnnotationConfig.SlotMapping mapping : config.slotsFor(simpleName, fqn)) {
                SlotValue slot = new SlotValue();
                slot.source = simpleName;
                slot.inclusive = inclusiveValue;

                if (annotationHasGroups) {
                    slot.state = TypeIndex.STATE_EXCLUDED;
                } else if (mapping.attribute == null || mapping.attribute.isBlank()) {
                    // アノテーションの有無で固定値を入れる（@Positive など）
                    Optional<Long> fixed = Literals.parseIntegerLiteral(mapping.fixedValue);
                    if (fixed.isPresent()) {
                        slot.intValue = fixed.get();
                        slot.state = TypeIndex.STATE_RESOLVED;
                    } else {
                        slot.state = TypeIndex.STATE_UNRESOLVED;
                    }
                    if (mapping.inclusive != null) {
                        slot.inclusive = mapping.inclusive ? "1" : "0";
                    }
                } else {
                    Expression value = annotation.attributes.get(mapping.attribute);
                    if (value == null) {
                        continue; // 属性が書かれていない
                    }
                    evaluate(value, context, slot);
                }
                merge(slots, mapping.slot, slot);
            }
        }

        SlotValue valueMin = slots.getOrDefault(AnnotationConfig.SLOT_VALUE_MIN, new SlotValue());
        SlotValue valueMax = slots.getOrDefault(AnnotationConfig.SLOT_VALUE_MAX, new SlotValue());
        SlotValue lengthMin = slots.getOrDefault(AnnotationConfig.SLOT_LENGTH_MIN, new SlotValue());
        SlotValue lengthMax = slots.getOrDefault(AnnotationConfig.SLOT_LENGTH_MAX, new SlotValue());
        SlotValue sizeMin = slots.getOrDefault(AnnotationConfig.SLOT_SIZE_MIN, new SlotValue());
        SlotValue sizeMax = slots.getOrDefault(AnnotationConfig.SLOT_SIZE_MAX, new SlotValue());
        SlotValue digitsInteger = slots.getOrDefault(AnnotationConfig.SLOT_DIGITS_INTEGER, new SlotValue());
        SlotValue digitsFraction = slots.getOrDefault(AnnotationConfig.SLOT_DIGITS_FRACTION, new SlotValue());

        List<String> row = new ArrayList<>();
        row.add(String.valueOf(n));
        row.add(filePath);
        row.add(className);
        row.add(methodName);
        row.add(process1);
        row.add(argIndex);
        row.add(fieldKind);
        row.add(fieldName);
        row.add(fieldType);
        row.add(isFinal);
        row.add(isVarArgs);
        row.add(rawAnnotations);
        row.add(parsed.parseError ? "PARSE_ERROR" : TypeIndex.STATE_RESOLVED);

        row.add(intText(valueMin));
        row.add(decText(valueMin));
        row.add(valueMin.state);
        row.add(valueMin.source);
        row.add(valueMin.inclusive);

        row.add(intText(valueMax));
        row.add(decText(valueMax));
        row.add(valueMax.state);
        row.add(valueMax.source);
        row.add(valueMax.inclusive);

        row.add(intText(lengthMin));
        row.add(intText(lengthMax));
        row.add(groupState(lengthMin, lengthMax));
        row.add(groupSource(lengthMin, lengthMax));

        row.add(intText(sizeMin));
        row.add(intText(sizeMax));
        row.add(groupState(sizeMin, sizeMax));
        row.add(groupSource(sizeMin, sizeMax));

        row.add(intText(digitsInteger));
        row.add(intText(digitsFraction));
        row.add(groupState(digitsInteger, digitsFraction));
        row.add(groupSource(digitsInteger, digitsFraction));

        row.add(nullRule);
        row.add(nullRuleSource);
        row.add(hasGroups ? "1" : "0");
        row.add(groupsValue);
        row.add(bindRequired);
        row.add(bindDefaultValue);
        row.add(String.valueOf(rootId));
        row.add(isStatic);
        row.add(accessModifier);

        return row;
    }

    // ===================================================================
    // 値の評価
    // ===================================================================

    private void evaluate(Expression expr, TypeIndex.TypeInfo context, SlotValue slot) {
        // 文字列で指定される小数（@DecimalMin("0.5") など）
        if (expr.isStringLiteralExpr()) {
            String text = expr.asStringLiteralExpr().getValue();
            Optional<Long> asInteger = Literals.parseIntegerLiteral(text);
            if (asInteger.isPresent()) {
                slot.intValue = asInteger.get();
                slot.state = TypeIndex.STATE_RESOLVED;
                return;
            }
            Optional<String> asDecimal = Literals.normalizeDecimal(text);
            if (asDecimal.isPresent()) {
                slot.decValue = asDecimal.get();
                slot.state = TypeIndex.STATE_RESOLVED;
                return;
            }
            slot.state = TypeIndex.STATE_UNRESOLVED;
            return;
        }
        if (expr.isDoubleLiteralExpr()) {
            Optional<String> asDecimal = Literals.normalizeDecimal(expr.asDoubleLiteralExpr().getValue());
            if (asDecimal.isPresent()) {
                slot.decValue = asDecimal.get();
                slot.state = TypeIndex.STATE_RESOLVED;
            } else {
                slot.state = TypeIndex.STATE_UNRESOLVED;
            }
            return;
        }

        Optional<Long> folded = Literals.fold(expr, name -> resolveName(name, context));
        if (folded.isPresent()) {
            slot.intValue = folded.get();
            slot.state = TypeIndex.STATE_RESOLVED;
        } else {
            slot.state = TypeIndex.STATE_UNRESOLVED;
        }
    }

    /** 名前参照（定数）を数値へ解決する */
    private Optional<Long> resolveName(String name, TypeIndex.TypeInfo context) {
        String known = config.knownConstant(name);
        if (known != null) {
            return Literals.parseIntegerLiteral(known);
        }
        TypeIndex.ConstantResult result = typeIndex.resolveConstant(context, name);
        return result.isResolved() ? Optional.of(result.value) : Optional.empty();
    }

    /** アノテーションの完全修飾名を、import から解決する（解決できなければ null） */
    private String resolveFqn(AnnotationParser.Parsed annotation, TypeIndex.TypeInfo context) {
        if (annotation.isQualified()) {
            return annotation.nameAsWritten;
        }
        if (context == null) {
            return null;
        }
        for (ImportInfo imported : typeIndex.importsOf(context.filePath)) {
            if (imported.isSingleTypeImport() && annotation.simpleName.equals(imported.typeName)) {
                return imported.name;
            }
        }
        return null;
    }

    // ===================================================================
    // スロットの併合・整形
    // ===================================================================

    private void merge(Map<String, SlotValue> slots, String slotName, SlotValue candidate) {
        SlotValue current = slots.get(slotName);
        if (current == null || !TypeIndex.STATE_RESOLVED.equals(current.state)) {
            slots.put(slotName, candidate);
        }
    }

    private String intText(SlotValue slot) {
        return slot.intValue == null ? NULL_VALUE : String.valueOf(slot.intValue);
    }

    private String decText(SlotValue slot) {
        return slot.decValue == null ? NULL_VALUE : slot.decValue;
    }

    /** 未解決 > 対象外 > 確定 > 該当なし の優先順で、グループの状態を決める */
    private String groupState(SlotValue a, SlotValue b) {
        int priority = Math.max(priorityOfState(a.state), priorityOfState(b.state));
        switch (priority) {
            case 3:
                return TypeIndex.STATE_UNRESOLVED;
            case 2:
                return TypeIndex.STATE_EXCLUDED;
            case 1:
                return TypeIndex.STATE_RESOLVED;
            default:
                return TypeIndex.STATE_NONE;
        }
    }

    private String groupSource(SlotValue a, SlotValue b) {
        if (!H.equals(a.source)) {
            return a.source;
        }
        return b.source;
    }

    private int priorityOfState(String state) {
        if (TypeIndex.STATE_UNRESOLVED.equals(state)) {
            return 3;
        }
        if (TypeIndex.STATE_EXCLUDED.equals(state)) {
            return 2;
        }
        if (TypeIndex.STATE_RESOLVED.equals(state)) {
            return 1;
        }
        return 0;
    }

    /** 空白禁止 > 空禁止 > null禁止 > null可 の順で、強い制約を採用する */
    private int priorityOfNullRule(String rule) {
        if (rule == null) {
            return 0;
        }
        switch (rule) {
            case "空白禁止":
                return 4;
            case "空禁止":
                return 3;
            case "null禁止":
                return 2;
            case "null可":
                return 1;
            default:
                return 0;
        }
    }
}
