package com.ast_tool.cleaner;

import com.github.javaparser.ast.expr.BinaryExpr;
import com.github.javaparser.ast.expr.Expression;
import com.github.javaparser.ast.expr.UnaryExpr;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.function.Function;

/**
 * Literals
 * リテラルのトリミング（数値化・正規化）と、定数式の畳み込みを行う。
 *
 * ・整数リテラル：L接尾辞、_区切り、16進数(0x)・8進数(0)・2進数(0b)、単項マイナスに対応する
 * ・小数：BigDecimalで正規化した10進数の文字列にする（浮動小数点の誤差を避けるため）
 * ・定数式：+ - * / % と括弧、および名前参照（解決関数に委譲）を畳み込む
 */
public final class Literals {

    private Literals() {
    }

    /** Javaの整数リテラル表記を数値に変換する。変換できない場合は empty。 */
    public static Optional<Long> parseIntegerLiteral(String raw) {
        if (raw == null) {
            return Optional.empty();
        }
        String text = raw.trim().replace("_", "");
        if (text.isEmpty()) {
            return Optional.empty();
        }

        boolean negative = false;
        while (text.startsWith("-") || text.startsWith("+")) {
            if (text.startsWith("-")) {
                negative = !negative;
            }
            text = text.substring(1).trim();
        }
        if (text.isEmpty()) {
            return Optional.empty();
        }

        if (text.endsWith("L") || text.endsWith("l")) {
            text = text.substring(0, text.length() - 1);
        }
        if (text.isEmpty()) {
            return Optional.empty();
        }

        int radix = 10;
        if (text.length() > 2 && (text.startsWith("0x") || text.startsWith("0X"))) {
            radix = 16;
            text = text.substring(2);
        } else if (text.length() > 2 && (text.startsWith("0b") || text.startsWith("0B"))) {
            radix = 2;
            text = text.substring(2);
        } else if (text.length() > 1 && text.startsWith("0")) {
            radix = 8;
            text = text.substring(1);
        }

        Long value;
        try {
            value = Long.parseLong(text, radix);
        } catch (NumberFormatException e) {
            try {
                value = Long.parseUnsignedLong(text, radix);
            } catch (NumberFormatException e2) {
                return Optional.empty();
            }
        }
        return Optional.of(negative ? -value : value);
    }

    /** 小数を正規化した10進数の文字列にする。変換できない場合は empty。 */
    public static Optional<String> normalizeDecimal(String raw) {
        if (raw == null) {
            return Optional.empty();
        }
        String text = raw.trim().replace("_", "");
        if (text.endsWith("d") || text.endsWith("D") || text.endsWith("f") || text.endsWith("F")) {
            text = text.substring(0, text.length() - 1);
        }
        if (text.isEmpty()) {
            return Optional.empty();
        }
        try {
            BigDecimal decimal = new BigDecimal(text);
            if (decimal.scale() > 0) {
                decimal = decimal.stripTrailingZeros();
            }
            return Optional.of(decimal.toPlainString());
        } catch (NumberFormatException e) {
            return Optional.empty();
        }
    }

    /** 文字列が整数として扱える表記かどうか */
    public static boolean isIntegerText(String raw) {
        return parseIntegerLiteral(raw).isPresent();
    }

    /**
     * 整数の定数式を畳み込む。
     *
     * @param nameResolver 名前参照（MAX_LEN、Integer.MAX_VALUE など）を数値へ解決する関数
     * @return 確定した値。確定できない場合は empty
     */
    public static Optional<Long> fold(Expression expr, Function<String, Optional<Long>> nameResolver) {
        if (expr == null) {
            return Optional.empty();
        }
        if (expr.isEnclosedExpr()) {
            return fold(expr.asEnclosedExpr().getInner(), nameResolver);
        }
        if (expr.isIntegerLiteralExpr()) {
            return parseIntegerLiteral(expr.asIntegerLiteralExpr().getValue());
        }
        if (expr.isLongLiteralExpr()) {
            return parseIntegerLiteral(expr.asLongLiteralExpr().getValue());
        }
        if (expr.isStringLiteralExpr()) {
            return parseIntegerLiteral(expr.asStringLiteralExpr().getValue());
        }
        if (expr.isNameExpr()) {
            return nameResolver.apply(expr.asNameExpr().getNameAsString());
        }
        if (expr.isFieldAccessExpr()) {
            // Integer.MAX_VALUE のような修飾付きの参照は、まず全体で、次に最後の識別子で解決する
            String full = expr.toString();
            Optional<Long> byFull = nameResolver.apply(full);
            if (byFull.isPresent()) {
                return byFull;
            }
            return nameResolver.apply(expr.asFieldAccessExpr().getNameAsString());
        }
        if (expr.isUnaryExpr()) {
            UnaryExpr unary = expr.asUnaryExpr();
            Optional<Long> inner = fold(unary.getExpression(), nameResolver);
            if (inner.isEmpty()) {
                return Optional.empty();
            }
            switch (unary.getOperator()) {
                case MINUS:
                    return Optional.of(-inner.get());
                case PLUS:
                    return inner;
                default:
                    return Optional.empty();
            }
        }
        if (expr.isBinaryExpr()) {
            BinaryExpr binary = expr.asBinaryExpr();
            Optional<Long> left = fold(binary.getLeft(), nameResolver);
            Optional<Long> right = fold(binary.getRight(), nameResolver);
            if (left.isEmpty() || right.isEmpty()) {
                return Optional.empty();
            }
            long l = left.get();
            long r = right.get();
            try {
                switch (binary.getOperator()) {
                    case PLUS:
                        return Optional.of(l + r);
                    case MINUS:
                        return Optional.of(l - r);
                    case MULTIPLY:
                        return Optional.of(l * r);
                    case DIVIDE:
                        return r == 0 ? Optional.empty() : Optional.of(l / r);
                    case REMAINDER:
                        return r == 0 ? Optional.empty() : Optional.of(l % r);
                    default:
                        return Optional.empty();
                }
            } catch (ArithmeticException e) {
                return Optional.empty();
            }
        }
        return Optional.empty();
    }
}
