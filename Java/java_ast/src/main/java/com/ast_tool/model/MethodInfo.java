package com.ast_tool.model;

import java.util.ArrayList;
import java.util.List;

/**
 * MethodInfo
 * TS版 method_info.ts の Java移植版。
 * JSON系のモデル（v1のJsonAppLevelType等）は廃止し、
 * 2種類のCSV行（ソースファイルレベル・メソッドレベル）に対応するモデルのみを定義する。
 *
 * ===== 今回の修正で追加した固定値 =====
 * ・processContent = "const"（定数行）、"type"（型情報行）
 * ・process2 = -2（定数行のマーカー）、-3（型情報行のマーカー）
 * ・methodType = "record"（record内の宣言コンストラクタ）、
 * "record+暗黙"（暗黙の正準コンストラクタの合成行）
 *
 * いずれも既存の座標・固定値と衝突しない値を選んでいる。
 * （構造行は process2 が1以上、引数行は0、enum行は-1）
 */
public class MethodInfo {

    public static final int MAX_NEST_DEPTH = 9;
    public static final int MAX_ARG_COLUMNS = 20;
    public static final String ARGUMENT_ROW_CONTENT = "引数";
    public static final String NO_ROLE_TEXT = "記載なし";
    public static final String HYPHEN = "-";

    // --- 特殊行の processContent ---
    public static final String ENUM_ROW_CONTENT = "enum";
    public static final String CONST_ROW_CONTENT = "const";
    public static final String TYPE_ROW_CONTENT = "type";

    // --- 特殊行のマーカー（process2に入る値）---
    public static final int ENUM_ROW_MARKER = -1;
    public static final int CONST_ROW_MARKER = -2;
    public static final int TYPE_ROW_MARKER = -3;

    // --- record用のmethodType固定値 ---
    public static final String METHOD_TYPE_RECORD = "record";
    public static final String METHOD_TYPE_RECORD_IMPLICIT = "record+暗黙";

    // --- 型情報行のキーワード ---
    public static final String TYPE_INFO_PACKAGE = "package";
    public static final String TYPE_INFO_OUTER = "outer";
    public static final String TYPE_INFO_EXTENDS = "extends";
    public static final String TYPE_INFO_IMPLEMENTS = "implements";
    // 型の種別（CLASS / INTERFACE / ENUM / RECORD）。ソースの宣言から確定できる事実
    public static final String TYPE_INFO_KIND = "kind";
    // 型（クラス・interface・record）の型パラメータ。例: "typeparam T"、"typeparam T extends Number"
    public static final String TYPE_INFO_TYPE_PARAM = "typeparam";
    // メソッド・コンストラクタの型パラメータ。例: "methodtypeparam 3 T extends Number"
    // （3 はそのメソッドの process1。名前だけでなく上限も、宣言の記述のまま出力する）
    public static final String TYPE_INFO_METHOD_TYPE_PARAM = "methodtypeparam";

    // ソースファイルレベルCSVの1行
    // 1ファイルにつき「クラス外(-)行」が必ず1行、加えてクラス数分の行が追加される
    public static class SourceFileRow {
        public String appName;
        public String fileName;
        public String directoryPath;
        public String className; // クラスが無い/クラス外の場合は "-"
        public String importList; // クラス外(-)行にのみ実際の値。クラス行では "-"
        public int lineCount; // クラス外(-)行にのみ実際の値。クラス行では -1 固定
        public int methodCount; // その行が表すスコープ内のメソッド数
        public int variableCount; // その行が表すスコープ内の変数の数
        public int constantCount; // その行が表すスコープ内の定数の数
    }

    public static final String[] SOURCE_FILE_ROW_HEADER = {
            "appName", "fileName", "directoryPath", "className", "importList",
            "lineCount", "methodCount", "variableCount", "constantCount"
    };

    // メソッドレベルCSVの1行
    // 1メソッド/コンストラクタにつき、制御構造の処理単位ごとに1行＋引数専用行が1行
    public static class MethodRow {
        public String filePath;
        public String className; // クラスが無ければ拡張子付きファイル名
        public String methodName;
        public int[] processCoords; // 長さ9固定 [処理1, 処理2, ..., 処理9]
        public String processContent; // 引数専用行では固定文字列「引数」
        public String role; // なければ「記載なし」
        public String returnType;
        public String methodType; // 例: "静的+抽象"。該当なしは "-"
        public String accessModifier; // 修飾子そのまま。なければ "-"
        public String[] args; // 長さ20固定。空きは "-"
    }

    public static List<String> buildMethodRowHeader() {
        List<String> header = new ArrayList<>();
        header.add("filePath");
        header.add("className");
        header.add("methodName");
        for (int i = 1; i <= MAX_NEST_DEPTH; i++) {
            header.add("process" + i);
        }
        header.add("processContent");
        header.add("role");
        header.add("returnType");
        header.add("methodType");
        header.add("accessModifier");
        for (int i = 1; i <= MAX_ARG_COLUMNS; i++) {
            header.add("arg" + i);
        }
        return header;
    }

    // ===================================================
    // フィールドレベルCSVの1行（3つ目のCSV）
    // クラスのフィールド（fieldKind="field"）と、メソッド/コンストラクタの
    // 引数（fieldKind="parameter"）の両方を、同じ構造で扱う。
    // recordの構成要素は fieldKind="field"・isFinal=1 として扱う。
    //
    // 【今回の追加】isStatic・accessModifier を末尾に追加した（既存の列は変更しない）。
    // ・isStatic … staticフィールドは1。interfaceのフィールドは暗黙にstatic finalのため1（isFinalも1）。
    // ・accessModifier … フィールドの修飾子をソースの記述どおり（例: "private static final"）。
    //   無ければ "-"。引数行（fieldKind="parameter"）とrecordの構成要素は常に "-"。
    //   メソッド行のaccessModifierと同じ規則で、解釈（パッケージプライベート等）はCleanerが行う。
    //
    // センチネル値の方針：
    // validationMin / validationMax = -1 … 該当する検証アノテーションなし、
    // または数値化できない（定数参照・演算式等）
    // nullable = -1 … NotNull系の有無を判定できるアノテーション自体が見つからなかった
    // 0: 明示的にnullable不可、1: 明示的にnullable可
    //
    // 【今回の修正】validationMin / validationMax を long に拡張した。
    // Bean Validationの@Min/@Maxはlong、@Sizeはintを取るため、intでは表現できない
    // 値（Long.MAX_VALUE等）が -1 に落ちていた。CSV上は10進数の整数表記で出力する。
    // ===================================================
    public static class FieldRow {
        public String filePath;
        public String className;
        public String methodName; // fieldKind="field"の場合はnull
        public String fieldKind; // "field" or "parameter"
        public String fieldName;
        public String fieldType;
        public boolean isFinal;
        public boolean isStatic; // 今回追加。interfaceのフィールドは暗黙にstaticのため true
        public String accessModifier; // 今回追加。修飾子そのまま。無ければ "-"
        public long validationMin; // -1: 該当なし／数値化できない
        public long validationMax; // -1: 該当なし／数値化できない
        public int nullable; // -1: 判定不能 / 0: NotNull系あり / 1: 明示的にnullable
        public String rawAnnotations; // 付与されている全アノテーションの生テキスト。無ければ "-"
    }

    public static final String[] FIELD_ROW_HEADER = {
            "filePath", "className", "methodName", "fieldKind", "fieldName", "fieldType",
            "isFinal", "validationMin", "validationMax", "nullable", "rawAnnotations",
            "isStatic", "accessModifier"
    };
}
