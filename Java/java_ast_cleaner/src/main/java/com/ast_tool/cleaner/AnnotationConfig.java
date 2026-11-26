package com.ast_tool.cleaner;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.io.File;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * AnnotationConfig
 * 言語固有のアノテーションを、言語非依存の意味（スロット）へ対応づける表。
 * lang_data_models が型を対応づけるのと同じ役割で、横展開では言語ごとに用意する。
 *
 * キーは既定で単純名。意味が異なる同名のアノテーションがある場合に限り、
 * fqn（完全修飾名）を指定して個別に対応づける。
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public class AnnotationConfig {

    // --- スロット名 ---
    public static final String SLOT_VALUE_MIN = "VALUE_MIN";
    public static final String SLOT_VALUE_MAX = "VALUE_MAX";
    public static final String SLOT_LENGTH_MIN = "LENGTH_MIN";
    public static final String SLOT_LENGTH_MAX = "LENGTH_MAX";
    public static final String SLOT_SIZE_MIN = "SIZE_MIN";
    public static final String SLOT_SIZE_MAX = "SIZE_MAX";
    public static final String SLOT_DIGITS_INTEGER = "DIGITS_INTEGER";
    public static final String SLOT_DIGITS_FRACTION = "DIGITS_FRACTION";

    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class SlotMapping {
        public String annotation; // 単純名
        public String fqn; // 任意。指定時は完全修飾名での一致を優先する
        public String attribute; // 属性名。null の場合はアノテーションの有無で fixedValue を入れる
        public String slot;
        public String fixedValue; // attribute が null のときに入れる値
        public Boolean inclusive; // 境界を含むかどうか（固定値の場合）
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class NullRuleMapping {
        public String annotation;
        public String fqn;
        public String rule; // null禁止 / 空禁止 / 空白禁止 / null可
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class AttributeMapping {
        public String annotation;
        public String fqn;
        public String attribute;
        public String column; // BIND_REQUIRED / BIND_DEFAULT_VALUE
    }

    public List<SlotMapping> slots = new ArrayList<>();
    public List<NullRuleMapping> nullRules = new ArrayList<>();
    public List<AttributeMapping> inclusiveAttributes = new ArrayList<>();
    public List<AttributeMapping> bindingAttributes = new ArrayList<>();
    public Map<String, String> knownConstants = new HashMap<>();

    public static AnnotationConfig load(String path) throws Exception {
        if (path == null || path.isBlank()) {
            return new AnnotationConfig();
        }
        File file = new File(path);
        if (!file.exists()) {
            System.err.println("アノテーションconfigが見つかりません（スロット化を行いません）: " + path);
            return new AnnotationConfig();
        }
        return new ObjectMapper().readValue(file, AnnotationConfig.class);
    }

    /** 指定したアノテーションに対応するスロット定義を返す */
    public List<SlotMapping> slotsFor(String simpleName, String fqn) {
        List<SlotMapping> result = new ArrayList<>();
        for (SlotMapping mapping : slots) {
            if (matches(mapping.annotation, mapping.fqn, simpleName, fqn)) {
                result.add(mapping);
            }
        }
        return result;
    }

    public String nullRuleFor(String simpleName, String fqn) {
        for (NullRuleMapping mapping : nullRules) {
            if (matches(mapping.annotation, mapping.fqn, simpleName, fqn)) {
                return mapping.rule;
            }
        }
        return null;
    }

    public String inclusiveAttributeFor(String simpleName, String fqn) {
        for (AttributeMapping mapping : inclusiveAttributes) {
            if (matches(mapping.annotation, mapping.fqn, simpleName, fqn)) {
                return mapping.attribute;
            }
        }
        return null;
    }

    public List<AttributeMapping> bindingsFor(String simpleName, String fqn) {
        List<AttributeMapping> result = new ArrayList<>();
        for (AttributeMapping mapping : bindingAttributes) {
            if (matches(mapping.annotation, mapping.fqn, simpleName, fqn)) {
                result.add(mapping);
            }
        }
        return result;
    }

    /** 既知の定数（Integer.MAX_VALUE 等）。無ければ null。 */
    public String knownConstant(String name) {
        return knownConstants.get(name);
    }

    private boolean matches(String configAnnotation, String configFqn, String simpleName, String fqn) {
        if (configFqn != null && !configFqn.isBlank()) {
            return fqn != null && configFqn.equals(fqn);
        }
        return configAnnotation != null && configAnnotation.equals(simpleName);
    }
}
