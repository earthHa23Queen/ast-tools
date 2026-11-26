package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.model.GeneratedValue;
import com.ast_tool.junit.common.model.TestDataInstruction;
import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;

import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * Mirror Y for scalar values.
 *
 * <ul>
 *   <li>value_length (length_*): string length for STRING / CHAR, or the numeric range for NUMBER / DECIMAL.</li>
 *   <li>digit_length (digit_*): the number of integer digits for NUMBER / DECIMAL. DECIMAL also gets
 *       validationFraction fraction digits.</li>
 * </ul>
 * array_length is resolved by ContainerSizeResolver; filename_length / filevolume_size when a FILE value is generated.
 *
 * <p>Numeric boundaries honor validationMinInclusive / validationMaxInclusive (0 = exclusive).
 * For an exclusive boundary, length_min / length_max are the nearest valid values and
 * length_min_minus_1 / length_max_plus_1 are the boundary values themselves.
 * The step is 1 for NUMBER. For DECIMAL it is 10^-validationFraction, or the scale of the boundary value
 * when validationFraction is not defined (for example 0.5 → 0.1, 0 → 1).
 *
 * <p>A boundary that is not defined, or a negative length, is reported as UNREPRESENTABLE.
 */
public final class MirrorYValueGenerator {

    private final NormalValueGenerator normal = new NormalValueGenerator();

    public GeneratedValue generate(TestDataInstruction instruction, String mirrorId) {
        String id = MirrorId.parse(mirrorId).symbolicId();
        if (isDigitLength(id)) {
            return digits(instruction, id);
        }
        if (!isValueLength(id)) {
            throw new IllegalStateException("Unsupported Mirror Y ID: " + mirrorId);
        }

        String conv = instruction.convModel().toUpperCase();
        if ("STRING".equals(conv) || "CHAR".equals(conv)) {
            if ("length_null".equals(id)) {
                return GeneratedValue.nullValue();
            }
            if ("length_empty".equals(id)) {
                return GeneratedValue.emptyValue();
            }
            Integer length = stringLength(instruction, id);
            return length == null ? normal.generate(instruction) : GeneratedValue.value("A".repeat(length));
        }

        return switch (id) {
            case "length_null" -> GeneratedValue.nullValue();
            case "length_empty" -> GeneratedValue.emptyValue();
            case "length_min" -> numericBoundary(instruction, Boundary.MIN);
            case "length_min_minus_1" -> numericBoundary(instruction, Boundary.MIN_MINUS_ONE);
            case "length_max" -> numericBoundary(instruction, Boundary.MAX);
            case "length_max_plus_1" -> numericBoundary(instruction, Boundary.MAX_PLUS_ONE);
            case "length_normal_mid" -> numericMiddle(instruction);
            default -> throw new IllegalStateException("Unsupported Mirror Y ID: " + mirrorId);
        };
    }

    /** X + Y for STRING / CHAR: the X seed repeated to the Y length. */
    public GeneratedValue fill(TestDataInstruction instruction, String mirrorId, String seed) {
        String id = MirrorId.parse(mirrorId).symbolicId();
        if (!isValueLength(id)) {
            throw new IllegalStateException(
                    "Combination not defined: Mirror X with Mirror Y " + id + " for " + instruction.key()
            );
        }
        if ("length_null".equals(id)) {
            return GeneratedValue.nullValue();
        }
        if ("length_empty".equals(id)) {
            return GeneratedValue.emptyValue();
        }
        Integer length = stringLength(instruction, id);
        return GeneratedValue.value(length == null ? seed : GeneratorSupport.cycle(seed, length));
    }

    /**
     * Y + Z: keeps the Z pattern and fits it to the Y length.
     * Longer: the filler is added in front. Shorter: the last code points are kept.
     */
    public GeneratedValue fit(TestDataInstruction instruction, String mirrorId, String value, String filler) {
        String id = MirrorId.parse(mirrorId).symbolicId();
        if (!isValueLength(id)) {
            throw new IllegalStateException(
                    "Combination not defined: Mirror Z with Mirror Y " + id + " for " + instruction.key()
            );
        }
        if ("length_null".equals(id)) {
            return GeneratedValue.nullValue();
        }
        if ("length_empty".equals(id)) {
            return GeneratedValue.emptyValue();
        }
        Integer length = stringLength(instruction, id);
        if (length == null) {
            return GeneratedValue.value(value);
        }
        int current = GeneratorSupport.codePointLength(value);
        if (length >= current) {
            return GeneratedValue.value(GeneratorSupport.cycle(filler, length - current) + value);
        }
        return GeneratedValue.value(GeneratorSupport.lastCodePoints(value, length));
    }

    public static boolean isValueLength(String id) {
        return id.startsWith("length_");
    }

    public static boolean isDigitLength(String id) {
        return id.startsWith("digit_");
    }

    /**
     * The target length of a value_length ID for a string (length_min / _minus_1 / _max / _plus_1 / _normal_mid).
     * Returns null for length_normal_mid without any boundary.
     */
    private static Integer stringLength(TestDataInstruction i, String id) {
        int length;
        switch (id) {
            case "length_min" -> length = requiredInt(i.validationMin(), "validationMin", i);
            case "length_min_minus_1" -> length = requiredInt(i.validationMin(), "validationMin", i) - 1;
            case "length_max" -> length = requiredInt(i.validationMax(), "validationMax", i);
            case "length_max_plus_1" -> length = requiredInt(i.validationMax(), "validationMax", i) + 1;
            case "length_normal_mid" -> {
                return middle(GeneratorSupport.optionalInt(i.validationMin()), GeneratorSupport.optionalInt(i.validationMax()), 0);
            }
            default -> throw new IllegalStateException("Not a string length Mirror Y ID: " + id);
        }
        return nonNegative(length, i);
    }

    private GeneratedValue digits(TestDataInstruction i, String id) {
        String conv = i.convModel().toUpperCase();
        if (!"NUMBER".equals(conv) && !"DECIMAL".equals(conv)) {
            throw new IllegalStateException(
                    "Mirror Y " + id + " is defined for NUMBER / DECIMAL only: " + i.key()
            );
        }
        int count;
        switch (id) {
            case "digit_null" -> {
                return GeneratedValue.nullValue();
            }
            case "digit_min" -> count = requiredInt(i.validationMin(), "validationMin", i);
            case "digit_min_minus_1" -> count = requiredInt(i.validationMin(), "validationMin", i) - 1;
            case "digit_max" -> count = requiredInt(i.validationMax(), "validationMax", i);
            case "digit_max_plus_1" -> count = requiredInt(i.validationMax(), "validationMax", i) + 1;
            case "digit_normal_mid" -> {
                Integer middle = middle(GeneratorSupport.optionalInt(i.validationMin()), GeneratorSupport.optionalInt(i.validationMax()), 1);
                if (middle == null) {
                    return normal.generate(i);
                }
                count = middle;
            }
            default -> throw new IllegalStateException("Unsupported Mirror Y ID: " + id);
        }
        return GeneratedValue.value(digitText(i, nonNegative(count, i)));
    }

    /** Integer part of count digits ("1" repeated). DECIMAL also gets validationFraction fraction digits. */
    static String digitText(TestDataInstruction i, int count) {
        String text = "1".repeat(count);
        if ("DECIMAL".equalsIgnoreCase(i.convModel())) {
            Integer fraction = GeneratorSupport.optionalInt(i.validationFraction());
            if (fraction != null && fraction > 0) {
                text = text + "." + "1".repeat(fraction);
            }
        }
        return text;
    }

    private static Integer middle(Integer min, Integer max, int lowest) {
        if (min != null && max != null) {
            return min + Math.max(0, max - min) / 2;
        }
        if (min != null) {
            return Math.max(min, 1);
        }
        if (max != null) {
            return Math.max(lowest, max / 2);
        }
        return null;
    }

    private GeneratedValue numericBoundary(TestDataInstruction i, Boundary boundary) {
        String conv = i.convModel().toUpperCase();
        if (!"NUMBER".equals(conv) && !"DECIMAL".equals(conv)) {
            throw new IllegalStateException(
                    "Mirror Y boundary generation unsupported for convModel=" + i.convModel() + ": " + i.key()
            );
        }
        BigDecimal value = switch (boundary) {
            case MIN, MIN_MINUS_ONE -> {
                BigDecimal min = requiredDecimal(i.validationMin(), "validationMin", i);
                BigDecimal step = step(i, min);
                boolean exclusive = isExclusive(i.validationMinInclusive());
                if (boundary == Boundary.MIN) {
                    yield exclusive ? min.add(step) : min;
                }
                yield exclusive ? min : min.subtract(step);
            }
            case MAX, MAX_PLUS_ONE -> {
                BigDecimal max = requiredDecimal(i.validationMax(), "validationMax", i);
                BigDecimal step = step(i, max);
                boolean exclusive = isExclusive(i.validationMaxInclusive());
                if (boundary == Boundary.MAX) {
                    yield exclusive ? max.subtract(step) : max;
                }
                yield exclusive ? max : max.add(step);
            }
        };
        return GeneratedValue.value(normalize(value));
    }

    private GeneratedValue numericMiddle(TestDataInstruction i) {
        String conv = i.convModel().toUpperCase();
        if (!"NUMBER".equals(conv) && !"DECIMAL".equals(conv)) {
            return normal.generate(i);
        }
        BigDecimal min = GeneratorSupport.optionalDecimal(i.validationMin());
        BigDecimal max = GeneratorSupport.optionalDecimal(i.validationMax());

        if (min == null && max == null) {
            return normal.generate(i);
        }
        BigDecimal value;
        if (min != null && max != null) {
            value = min.add(max).divide(BigDecimal.valueOf(2), 16, RoundingMode.HALF_UP);
        } else if (min != null) {
            value = min;
        } else {
            value = max;
        }
        return GeneratedValue.value(normalize(value));
    }

    private static BigDecimal step(TestDataInstruction i, BigDecimal bound) {
        if (!"DECIMAL".equalsIgnoreCase(i.convModel())) {
            return BigDecimal.ONE;
        }
        Integer fraction = GeneratorSupport.optionalInt(i.validationFraction());
        if (fraction != null && fraction >= 0) {
            return BigDecimal.ONE.movePointLeft(fraction);
        }
        int scale = bound.stripTrailingZeros().scale();
        return scale <= 0 ? BigDecimal.ONE : BigDecimal.ONE.movePointLeft(scale);
    }

    private static boolean isExclusive(String inclusive) {
        return inclusive != null && "0".equals(inclusive.trim());
    }

    private static int requiredInt(String value, String name, TestDataInstruction i) {
        Integer parsed = GeneratorSupport.optionalInt(value);
        if (parsed == null) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.BOUNDARY_UNDEFINED,
                    name + " is not defined for " + i.key()
            );
        }
        return parsed;
    }

    private static BigDecimal requiredDecimal(String value, String name, TestDataInstruction i) {
        BigDecimal parsed = GeneratorSupport.optionalDecimal(value);
        if (parsed == null) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.BOUNDARY_UNDEFINED,
                    name + " is not defined for " + i.key()
            );
        }
        return parsed;
    }

    private static int nonNegative(int length, TestDataInstruction i) {
        if (length < 0) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.NEGATIVE_SIZE,
                    "Length would be negative (" + length + ") for " + i.key()
            );
        }
        return length;
    }

    private static String normalize(BigDecimal value) {
        return value.stripTrailingZeros().toPlainString();
    }

    private enum Boundary {
        MIN,
        MIN_MINUS_ONE,
        MAX,
        MAX_PLUS_ONE
    }
}
