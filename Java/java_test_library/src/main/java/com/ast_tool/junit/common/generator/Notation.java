package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;

import java.math.BigDecimal;
import java.math.BigInteger;

/**
 * How a numeric value is written when Mirror X is combined with a numeric Mirror Y
 * (value_length of NUMBER / DECIMAL, or digit_length).
 * Y decides the value (or the number of digits); X decides the notation.
 */
enum Notation {
    DECIMAL(10, false),
    FW_DECIMAL(10, true),
    BINARY(2, false),
    FW_BINARY(2, true),
    OCTAL(8, false),
    FW_OCTAL(8, true),
    HEX(16, false),
    FW_HEX(16, true);

    private final int radix;
    private final boolean fullWidth;

    Notation(int radix, boolean fullWidth) {
        this.radix = radix;
        this.fullWidth = fullWidth;
    }

    static Notation of(String xId) {
        return switch (xId) {
            case "hw_integer", "hw_float", "hw_decimal_system", "hw_numeric_value", "hw_numeric_char",
                 "numeric_integer", "numeric_decimal", "numeric_decimal_system", "numeric_root" -> DECIMAL;
            case "fw_integer", "fw_float", "fw_decimal_system", "fw_numeric_value", "fw_numeric_char" -> FW_DECIMAL;
            case "hw_binary", "numeric_binary" -> BINARY;
            case "fw_binary" -> FW_BINARY;
            case "hw_octal", "numeric_octal" -> OCTAL;
            case "fw_octal" -> FW_OCTAL;
            case "hw_hex", "numeric_hex" -> HEX;
            case "fw_hex" -> FW_HEX;
            default -> throw new IllegalStateException(
                    "Combination not defined: Mirror X " + xId + " with a numeric Mirror Y"
            );
        };
    }

    /** Writes a decimal value in this notation. A fraction cannot be written in base 2, 8 or 16. */
    String render(String decimal) {
        String text = decimal;
        if (radix != 10) {
            BigDecimal value = new BigDecimal(decimal);
            BigInteger integer;
            try {
                integer = value.toBigIntegerExact();
            } catch (ArithmeticException e) {
                throw new UnrepresentableValueException(
                        UnrepresentableReason.NOT_CONVERTIBLE,
                        decimal + " has a fraction and cannot be written in base " + radix,
                        e
                );
            }
            text = integer.toString(radix).toUpperCase();
        }
        return fullWidth ? GeneratorSupport.toFullWidth(text) : text;
    }

    /** Writes digits (ASCII '0'-'9' and '.') in the width of this notation. */
    String renderDigits(String digits) {
        return fullWidth ? GeneratorSupport.toFullWidth(digits) : digits;
    }
}
