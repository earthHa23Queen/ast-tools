package com.ast_tool.junit.common.generator;

import java.math.BigDecimal;

/** Small helpers shared by the Mirror generators. Lengths are counted in code points. */
final class GeneratorSupport {

    private GeneratorSupport() {
    }

    static boolean isUndefined(String value) {
        return value == null || value.isBlank() || "-".equals(value.trim());
    }

    /** An integer constraint. '-', blank and -1 mean "not defined". */
    static Integer optionalInt(String value) {
        if (isUndefined(value)) {
            return null;
        }
        try {
            int parsed = Integer.parseInt(value.trim());
            return parsed == -1 ? null : parsed;
        } catch (NumberFormatException e) {
            throw new IllegalStateException("Invalid integer constraint: " + value, e);
        }
    }

    /** A decimal constraint. '-', blank and -1 mean "not defined". */
    static BigDecimal optionalDecimal(String value) {
        if (isUndefined(value)) {
            return null;
        }
        try {
            BigDecimal parsed = new BigDecimal(value.trim());
            return parsed.compareTo(BigDecimal.valueOf(-1)) == 0 ? null : parsed;
        } catch (NumberFormatException e) {
            throw new IllegalStateException("Invalid decimal constraint: " + value, e);
        }
    }

    static int codePointLength(String value) {
        return value.codePointCount(0, value.length());
    }

    /** Repeats the code points of the seed until the length is reached. */
    static String cycle(String seed, int length) {
        if (length <= 0) {
            return "";
        }
        int[] points = seed.codePoints().toArray();
        if (points.length == 0) {
            throw new IllegalStateException("Seed is empty");
        }
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < length; i++) {
            out.appendCodePoint(points[i % points.length]);
        }
        return out.toString();
    }

    /** The last length code points of the value. */
    static String lastCodePoints(String value, int length) {
        int[] points = value.codePoints().toArray();
        StringBuilder out = new StringBuilder();
        for (int i = Math.max(0, points.length - length); i < points.length; i++) {
            out.appendCodePoint(points[i]);
        }
        return out.toString();
    }

    /** ASCII digits, letters and the signs used in numbers to their full-width forms. */
    static String toFullWidth(String ascii) {
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < ascii.length(); i++) {
            char c = ascii.charAt(i);
            if ((c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')) {
                out.append((char) (c - 0x21 + 0xFF01));
            } else if (c == '-') {
                out.append('－');
            } else if (c == '+') {
                out.append('＋');
            } else if (c == '.') {
                out.append('．');
            } else {
                out.append(c);
            }
        }
        return out.toString();
    }
}
