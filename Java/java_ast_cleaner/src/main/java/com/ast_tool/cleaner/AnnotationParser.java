package com.ast_tool.cleaner;

import com.github.javaparser.StaticJavaParser;
import com.github.javaparser.ast.body.BodyDeclaration;
import com.github.javaparser.ast.body.FieldDeclaration;
import com.github.javaparser.ast.expr.AnnotationExpr;
import com.github.javaparser.ast.expr.Expression;
import com.github.javaparser.ast.expr.MemberValuePair;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * AnnotationParser
 * rawAnnotations（アノテーションの生テキストを空白で連結したもの）を構文解析する。
 *
 * 空白での分割は行わない。文字列リテラルに空白・カンマ・`@` が入り得るため、
 * 区切り文字による分割では要素の境界を誤るためである。
 */
public final class AnnotationParser {

    /** 解析済みのアノテーション1件 */
    public static class Parsed {
        public final String nameAsWritten; // ソースの記述どおり（修飾付きならそのまま）
        public final String simpleName; // 単純名
        public final Map<String, Expression> attributes = new LinkedHashMap<>();

        Parsed(String nameAsWritten) {
            this.nameAsWritten = nameAsWritten;
            int lastDot = nameAsWritten.lastIndexOf('.');
            this.simpleName = lastDot >= 0 ? nameAsWritten.substring(lastDot + 1) : nameAsWritten;
        }

        public boolean isQualified() {
            return nameAsWritten.contains(".");
        }
    }

    /** 解析結果 */
    public static class Result {
        public final List<Parsed> annotations;
        public final boolean parseError;

        Result(List<Parsed> annotations, boolean parseError) {
            this.annotations = annotations;
            this.parseError = parseError;
        }
    }

    private AnnotationParser() {
    }

    public static Result parse(String rawAnnotations) {
        List<Parsed> result = new ArrayList<>();
        if (rawAnnotations == null || rawAnnotations.isBlank()
                || CsvUtil.HYPHEN.equals(rawAnnotations.trim())) {
            return new Result(result, false);
        }
        try {
            // アノテーションだけでは構文として成立しないため、ダミーのフィールド宣言に付けて解析する
            BodyDeclaration<?> declaration =
                    StaticJavaParser.parseBodyDeclaration(rawAnnotations.trim() + " Object __cleanerDummy__;");
            FieldDeclaration field = declaration.asFieldDeclaration();
            for (AnnotationExpr annotation : field.getAnnotations()) {
                result.add(toParsed(annotation));
            }
            return new Result(result, false);
        } catch (Exception e) {
            return new Result(result, true);
        }
    }

    /** すでにASTとして持っているアノテーション（引数の解析結果など）から変換する */
    public static List<Parsed> fromAnnotations(List<AnnotationExpr> annotations) {
        List<Parsed> result = new ArrayList<>();
        for (AnnotationExpr annotation : annotations) {
            result.add(toParsed(annotation));
        }
        return result;
    }

    private static Parsed toParsed(AnnotationExpr annotation) {
        Parsed parsed = new Parsed(annotation.getNameAsString());
        if (annotation.isSingleMemberAnnotationExpr()) {
            parsed.attributes.put("value", annotation.asSingleMemberAnnotationExpr().getMemberValue());
        } else if (annotation.isNormalAnnotationExpr()) {
            for (MemberValuePair pair : annotation.asNormalAnnotationExpr().getPairs()) {
                parsed.attributes.put(pair.getNameAsString(), pair.getValue());
            }
        }
        return parsed;
    }

    /**
     * 属性値をトリミングしたテキストにする。
     * 文字列リテラルは引用符とエスケープを除き、クラスリテラルは .class を除く。
     * 配列は {A, B} の形で保持する。
     */
    public static String trimValue(Expression expr) {
        if (expr == null) {
            return CsvUtil.HYPHEN;
        }
        if (expr.isStringLiteralExpr()) {
            return expr.asStringLiteralExpr().getValue();
        }
        if (expr.isCharLiteralExpr()) {
            return expr.asCharLiteralExpr().getValue();
        }
        if (expr.isBooleanLiteralExpr()) {
            return String.valueOf(expr.asBooleanLiteralExpr().getValue());
        }
        if (expr.isIntegerLiteralExpr() || expr.isLongLiteralExpr()) {
            return Literals.parseIntegerLiteral(expr.toString())
                    .map(String::valueOf)
                    .orElse(expr.toString());
        }
        if (expr.isDoubleLiteralExpr()) {
            return Literals.normalizeDecimal(expr.toString()).orElse(expr.toString());
        }
        if (expr.isClassExpr()) {
            String text = expr.toString();
            return text.endsWith(".class") ? text.substring(0, text.length() - ".class".length()) : text;
        }
        if (expr.isArrayInitializerExpr()) {
            List<String> values = new ArrayList<>();
            for (Expression element : expr.asArrayInitializerExpr().getValues()) {
                values.add(trimValue(element));
            }
            return "{" + String.join(", ", values) + "}";
        }
        return expr.toString();
    }

    /** 属性値の種類 */
    public static String valueKind(Expression expr) {
        if (expr == null) {
            return CsvUtil.HYPHEN;
        }
        if (expr.isStringLiteralExpr()) {
            return "string";
        }
        if (expr.isIntegerLiteralExpr() || expr.isLongLiteralExpr()) {
            return "int";
        }
        if (expr.isDoubleLiteralExpr()) {
            return "decimal";
        }
        if (expr.isBooleanLiteralExpr()) {
            return "boolean";
        }
        if (expr.isCharLiteralExpr()) {
            return "char";
        }
        if (expr.isClassExpr()) {
            return "class";
        }
        if (expr.isNameExpr() || expr.isFieldAccessExpr()) {
            return "name";
        }
        if (expr.isArrayInitializerExpr()) {
            return "array";
        }
        return "expr";
    }
}
