package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.model.DataRole;
import com.ast_tool.junit.common.model.GeneratedValue;
import com.ast_tool.junit.common.model.TestDataInstruction;
import com.ast_tool.junit.common.model.ValueState;

/**
 * Resolves the value of one scalar instruction from its Mirror axes.
 *
 * <p>Roles of the axes: Y decides the length / count / digits, X decides the characters (or the notation),
 * Z decides the pattern.
 * <ul>
 *   <li>X only: the X seed. For STRING / CHAR it is fitted into validationMin..validationMax
 *       (repeated when shorter, cut when longer).</li>
 *   <li>Y only: MirrorYValueGenerator.</li>
 *   <li>Z only: MirrorZValueGenerator.</li>
 *   <li>X + Y: STRING / CHAR → the X seed repeated to the Y length.
 *       NUMBER / DECIMAL → the Y value (or Y digits) written in the notation of X.</li>
 *   <li>X + Z, Y + Z, X + Y + Z: only the combinations of MirrorCombinations.</li>
 * </ul>
 * Other combinations are not defined and are thrown as defects.
 */
public final class MirrorValueResolver {

    private final MirrorXValueGenerator x = new MirrorXValueGenerator();
    private final MirrorYValueGenerator y = new MirrorYValueGenerator();
    private final MirrorZValueGenerator z = new MirrorZValueGenerator();
    private final NormalValueGenerator normal = new NormalValueGenerator();

    public GeneratedValue resolve(TestDataInstruction instruction) {
        if (instruction.dataRole() == DataRole.FIXED) {
            return GeneratedValue.value(instruction.fixedValue());
        }

        String xId = id(instruction.mirrorX());
        String yId = id(instruction.mirrorY());
        String zId = id(instruction.mirrorZ());

        if (xId == null && yId == null && zId == null) {
            return normal.generate(instruction);
        }
        if (zId != null) {
            return withZ(instruction, xId, yId, zId);
        }
        if (xId != null && yId != null) {
            return withXAndY(instruction, xId, yId);
        }
        if (yId != null) {
            return y.generate(instruction, yId);
        }
        return xOnly(instruction, xId);
    }

    private GeneratedValue xOnly(TestDataInstruction instruction, String xId) {
        String seed = x.seed(xId);
        if (!isString(instruction)) {
            return GeneratedValue.value(seed);
        }
        int length = GeneratorSupport.codePointLength(seed);
        Integer min = GeneratorSupport.optionalInt(instruction.validationMin());
        Integer max = GeneratorSupport.optionalInt(instruction.validationMax());
        if (min != null && length < min) {
            length = min;
        }
        if (max != null && length > max) {
            length = max;
        }
        return GeneratedValue.value(GeneratorSupport.cycle(seed, length));
    }

    private GeneratedValue withXAndY(TestDataInstruction instruction, String xId, String yId) {
        if (isString(instruction)) {
            return y.fill(instruction, yId, x.seed(xId));
        }
        if (isNumber(instruction)) {
            Notation notation = Notation.of(xId);
            GeneratedValue value = y.generate(instruction, yId);
            if (value.state() != ValueState.VALUE) {
                return value;
            }
            String text = MirrorYValueGenerator.isDigitLength(yId)
                    ? notation.renderDigits(value.serializedValue())
                    : notation.render(value.serializedValue());
            return GeneratedValue.value(text);
        }
        throw undefined(instruction);
    }

    private GeneratedValue withZ(TestDataInstruction instruction, String xId, String yId, String zId) {
        if (xId == null && yId == null) {
            return z.generate(instruction, zId);
        }
        if (xId != null && !MirrorCombinations.isXzPair(zId, xId)) {
            throw undefined(instruction);
        }
        String filler = MirrorCombinations.FILLER_FOR_Z_WITH_Y.get(zId);
        if (yId != null && filler == null) {
            throw undefined(instruction);
        }

        String pattern = xId == null
                ? z.generate(instruction, zId).serializedValue()
                : z.withX(zId, x.seed(xId));
        if (yId == null) {
            return GeneratedValue.value(pattern);
        }
        return y.fit(instruction, yId, pattern, filler);
    }

    private static boolean isString(TestDataInstruction instruction) {
        String conv = instruction.convModel().toUpperCase();
        return "STRING".equals(conv) || "CHAR".equals(conv);
    }

    private static boolean isNumber(TestDataInstruction instruction) {
        String conv = instruction.convModel().toUpperCase();
        return "NUMBER".equals(conv) || "DECIMAL".equals(conv);
    }

    private static IllegalStateException undefined(TestDataInstruction instruction) {
        return new IllegalStateException(
                "Combination not defined: X=" + instruction.mirrorX()
                        + " Y=" + instruction.mirrorY()
                        + " Z=" + instruction.mirrorZ()
                        + " convModel=" + instruction.convModel()
                        + ": " + instruction.key()
        );
    }

    private static String id(String value) {
        if (GeneratorSupport.isUndefined(value)) {
            return null;
        }
        return MirrorId.parse(value).symbolicId();
    }
}
