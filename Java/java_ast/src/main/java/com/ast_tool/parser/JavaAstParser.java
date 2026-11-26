package com.ast_tool.parser;

import com.ast_tool.AppConfig;
import com.ast_tool.model.MethodInfo;
import com.ast_tool.output.CsvOutput;
import com.github.javaparser.ParserConfiguration;
import com.github.javaparser.StaticJavaParser;
import com.github.javaparser.ast.CompilationUnit;
import com.github.javaparser.ast.Modifier;
import com.github.javaparser.ast.Node;
import com.github.javaparser.ast.body.BodyDeclaration;
import com.github.javaparser.ast.body.ClassOrInterfaceDeclaration;
import com.github.javaparser.ast.body.CompactConstructorDeclaration;
import com.github.javaparser.ast.body.ConstructorDeclaration;
import com.github.javaparser.ast.body.EnumConstantDeclaration;
import com.github.javaparser.ast.body.EnumDeclaration;
import com.github.javaparser.ast.body.FieldDeclaration;
import com.github.javaparser.ast.body.MethodDeclaration;
import com.github.javaparser.ast.body.Parameter;
import com.github.javaparser.ast.body.RecordDeclaration;
import com.github.javaparser.ast.body.TypeDeclaration;
import com.github.javaparser.ast.body.VariableDeclarator;
import com.github.javaparser.ast.comments.JavadocComment;
import com.github.javaparser.ast.expr.AnnotationExpr;
import com.github.javaparser.ast.expr.Expression;
import com.github.javaparser.ast.expr.FieldAccessExpr;
import com.github.javaparser.ast.expr.MemberValuePair;
import com.github.javaparser.ast.expr.NameExpr;
import com.github.javaparser.ast.expr.UnaryExpr;
import com.github.javaparser.ast.nodeTypes.NodeWithTypeParameters;
import com.github.javaparser.ast.stmt.BlockStmt;
import com.github.javaparser.ast.stmt.Statement;
import com.github.javaparser.ast.type.ClassOrInterfaceType;
import com.github.javaparser.ast.type.TypeParameter;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * JavaAstParser
 * TS版 parser.ts の Java移植版。
 * ソースファイルレベルCSV・メソッドレベルCSV・フィールドレベルCSVの3種類を組み立てて出力する。
 *
 * ===== 今回の修正 =====
 * ・修正1：synchronizedブロックの透過展開（StructureExtractor側）
 * ・修正2：record宣言の取り込み
 * ・修正3：検証アノテーションの境界値抽出の改善（名前付き形式・long・単項マイナス）と、
 * 定数参照の解決に必要な事実（型情報行・定数行）の出力
 * ・修正4：import・式に含まれるコメントの除去（AstText）
 * ・修正5：フィールド行に isStatic・accessModifier を追加（interfaceのフィールドは暗黙のstatic finalを反映）、
 * 型情報行に kind（型の種別）・typeparam（型パラメータ）・methodtypeparam（メソッドの型パラメータ）を追加
 *
 * 定数参照の「名前解決」はこのツールでは行わない。解決に必要な事実の出力にとどめ、
 * 解決はCleanerが行う（ASTツールを「ソースから確定できる事実の出力」に限定するため）。
 *
 * 処理は2フェーズ構成とする。
 * フェーズ1：全ファイルをパースして保持し、検証アノテーションの値に字句として現れる識別子名を収集する
 * フェーズ2：既存の行生成に加えて、型情報行（process2=-3）と定数行（process2=-2）を出力する
 *
 * ---
 * TS版との主な差分（言語仕様の違いによる意図的な調整）
 * ---
 * ・Javaにはトップレベル（クラス外）の関数・変数・定数が存在しないため、
 * 「クラス外(-)行」は必ず生成するが、methodCount/variableCount/constantCountは常に0になる。
 * ・ClassOrInterfaceDeclarationを対象にしているため、interfaceのdefault/staticメソッドも
 * 通常のメソッドとして処理される。ネストされたクラス（インナークラス）もfindAllで
 * 再帰的に検出され、個別のクラス行として扱われる。
 * ・enumはクラスと同じ枠組み（クラス行＋メソッド行）で対応した。列挙子の一覧を表す専用行
 * （processContent="enum"、処理2=-1）をメソッドレベルCSVに追加している。
 * ・recordもクラスと同じ枠組みで扱う（今回追加）。構成要素はフィールド行（isFinal=1）として、
 * 正準コンストラクタは引数行として出力する。暗黙の正準コンストラクタは合成行1行で表す。
 * ・非同期(async)はJavaに存在しないため常にハイフン。代わりにsynchronized/finalを
 * methodTypeに追加した（独自拡張）。
 * ・戻り値型はTS版に合わせ、生の型テキスト（void等）をそのまま使う。
 */
public class JavaAstParser {

    private final AppConfig config;
    private final StructureExtractor structureExtractor = new StructureExtractor();

    /**
     * フェーズ1で収集する、検証アノテーション（@Min/@Max/@Size）の値に
     * 字句として現れる識別子名。名前の解決は行わない（字句一致のみ）。
     * そのため、実際には参照されていない同名の定数も定数行として出力されることがある。
     */
    private final Set<String> referencedConstantNames = new HashSet<>();

    public JavaAstParser(AppConfig config) {
        this.config = config;
    }

    /** フェーズ1でパース結果を保持するための入れ物 */
    private static class ParsedFile {
        final CompilationUnit cu;
        final String fileName;
        final String directoryPath;
        final String filePath;

        ParsedFile(CompilationUnit cu, String fileName, String directoryPath, String filePath) {
            this.cu = cu;
            this.fileName = fileName;
            this.directoryPath = directoryPath;
            this.filePath = filePath;
        }
    }

    public boolean execParse() {

        List<MethodInfo.SourceFileRow> sourceFileRows = new ArrayList<>();
        List<MethodInfo.MethodRow> methodRows = new ArrayList<>();
        List<MethodInfo.FieldRow> fieldRows = new ArrayList<>();

        StaticJavaParser.getParserConfiguration()
                .setLanguageLevel(ParserConfiguration.LanguageLevel.JAVA_21);

        try {
            List<Path> sourceFiles;
            try (Stream<Path> walk = Files.walk(Paths.get(config.getTargetAppDir()))) {
                sourceFiles = walk
                        .filter(Files::isRegularFile)
                        .filter(p -> p.toString().endsWith(".java"))
                        .filter(p -> !p.toString().contains(java.io.File.separator + "test" + java.io.File.separator))
                        .sorted()
                        .collect(Collectors.toList());
            }

            // ===== フェーズ1：全ファイルのパースと、参照されている識別子名の収集 =====
            List<ParsedFile> parsedFiles = new ArrayList<>();
            for (Path filePath : sourceFiles) {
                System.out.println(filePath.getFileName());
                try {
                    CompilationUnit cu = StaticJavaParser.parse(filePath);
                    parsedFiles.add(new ParsedFile(
                            cu,
                            filePath.getFileName().toString(),
                            relativizePath(filePath.getParent()),
                            relativizePath(filePath)));
                    collectReferencedConstantNames(cu);
                } catch (Exception parseEx) {
                    System.err.println("Parse Error: " + filePath + " -> " + parseEx.getMessage());
                }
            }

            // ===== フェーズ2：行の生成 =====
            for (ParsedFile parsed : parsedFiles) {
                try {
                    processSourceFile(parsed, sourceFileRows, methodRows, fieldRows);
                } catch (Exception buildEx) {
                    System.err.println("Build Error: " + parsed.filePath + " -> " + buildEx.getMessage());
                }
            }

            CsvOutput csvOutput = new CsvOutput();
            csvOutput.writeSourceFileCsv(sourceFileRows, config);
            csvOutput.writeMethodCsv(methodRows, config);
            csvOutput.writeFieldCsv(fieldRows, config);

        } catch (IOException e) {
            System.err.println("catch Error: " + e.getMessage());
            return false;
        }
        return true;
    }

    // ===================================================================
    // フェーズ1：検証アノテーションの値に現れる識別子名の収集
    // ===================================================================

    private void collectReferencedConstantNames(CompilationUnit cu) {
        for (AnnotationExpr ann : cu.findAll(AnnotationExpr.class)) {
            String name = simpleName(ann.getNameAsString());
            if (!isBoundAnnotation(name)) {
                continue;
            }
            for (Expression value : annotationValues(ann)) {
                collectIdentifierName(value);
            }
        }
    }

    /** 境界値の抽出対象となるアノテーションかどうか */
    private boolean isBoundAnnotation(String simpleName) {
        return simpleName.equals("Min") || simpleName.equals("Max") || simpleName.equals("Size");
    }

    /** アノテーションが持つ属性値をすべて返す（単一値形式・名前付き形式の両方に対応） */
    private List<Expression> annotationValues(AnnotationExpr ann) {
        List<Expression> values = new ArrayList<>();
        if (ann.isSingleMemberAnnotationExpr()) {
            values.add(ann.asSingleMemberAnnotationExpr().getMemberValue());
        } else if (ann.isNormalAnnotationExpr()) {
            for (MemberValuePair pair : ann.asNormalAnnotationExpr().getPairs()) {
                values.add(pair.getValue());
            }
        }
        return values;
    }

    /**
     * 値の式から識別子名を収集する。
     * MAX → MAX / -MAX → MAX / X.MAX・a.b.X.MAX → MAX（最後の識別子）
     * 整数リテラル・その他の式 → 収集しない
     */
    private void collectIdentifierName(Expression expr) {
        Expression e = unwrapSign(expr);
        if (e == null) {
            return;
        }
        if (e.isNameExpr()) {
            referencedConstantNames.add(e.asNameExpr().getNameAsString());
            return;
        }
        if (e.isFieldAccessExpr()) {
            referencedConstantNames.add(((FieldAccessExpr) e).getNameAsString());
        }
    }

    // ===================================================================
    // フェーズ2：行の生成
    // ===================================================================

    private void processSourceFile(
            ParsedFile parsed,
            List<MethodInfo.SourceFileRow> sourceFileRows,
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows) {

        CompilationUnit cu = parsed.cu;
        String fileName = parsed.fileName;
        String directoryPath = parsed.directoryPath;
        String filePathForMethod = parsed.filePath;

        // --- ハイフン行（クラス外）---
        // Javaにはトップレベルの関数・変数・定数が存在しないため、method/variable/constantは常に0
        // 【修正4】importに付いたコメントを除去する（" / " による分割位置がずれるのを防ぐ）
        List<String> importTexts = cu.getImports().stream()
                .map(AstText::printTrimmed)
                .collect(Collectors.toList());
        String importList = importTexts.isEmpty() ? MethodInfo.HYPHEN : String.join(" / ", importTexts);
        int lineCount = cu.getEnd().map(p -> p.line).orElse(0);

        MethodInfo.SourceFileRow hyphenRow = new MethodInfo.SourceFileRow();
        hyphenRow.appName = config.getTargetAppName();
        hyphenRow.fileName = fileName;
        hyphenRow.directoryPath = directoryPath;
        hyphenRow.className = MethodInfo.HYPHEN;
        hyphenRow.importList = importList;
        hyphenRow.lineCount = lineCount;
        hyphenRow.methodCount = 0;
        hyphenRow.variableCount = 0;
        hyphenRow.constantCount = 0;
        sourceFileRows.add(hyphenRow);

        // --- 型宣言（ネストされた型・ローカルの型も個別に扱う）---
        List<ClassOrInterfaceDeclaration> classes = cu.findAll(ClassOrInterfaceDeclaration.class);
        List<EnumDeclaration> enums = cu.findAll(EnumDeclaration.class);
        // 【修正2】record宣言を対象に追加する
        List<RecordDeclaration> records = cu.findAll(RecordDeclaration.class);

        if (classes.isEmpty() && enums.isEmpty() && records.isEmpty()) {
            // 【TS版のprocess1=0代表行に相当】このファイルには型宣言が一切無い。
            // Javaではpackage-info.java等、極めて稀なケースに限られる。
            methodRows.add(buildEmptyFileRow(filePathForMethod, fileName));
        }

        for (ClassOrInterfaceDeclaration cls : classes) {
            handleClassOrInterface(cls, cu, fileName, directoryPath, filePathForMethod,
                    sourceFileRows, methodRows, fieldRows);
        }

        for (EnumDeclaration en : enums) {
            handleEnum(en, cu, fileName, directoryPath, filePathForMethod,
                    sourceFileRows, methodRows, fieldRows);
        }

        for (RecordDeclaration rec : records) {
            handleRecord(rec, cu, fileName, directoryPath, filePathForMethod,
                    sourceFileRows, methodRows, fieldRows);
        }
    }

    // --- クラス / interface ---
    private void handleClassOrInterface(
            ClassOrInterfaceDeclaration cls,
            CompilationUnit cu,
            String fileName,
            String directoryPath,
            String filePathForMethod,
            List<MethodInfo.SourceFileRow> sourceFileRows,
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows) {

        addClassRow(sourceFileRows, cls, fileName, directoryPath);

        String clsName = cls.getNameAsString();

        addFieldRows(fieldRows, filePathForMethod, clsName, cls.getFields(), cls.isInterface());

        List<ConstructorDeclaration> constructors = cls.getConstructors();
        List<MethodDeclaration> methods = cls.getMethods();

        // コンストラクタを常に先頭（process1の若い番号）にし、その後メソッドへ連番で続ける
        int process1 = 0;
        int firstConstructorProcess1 = -1;

        // メソッド・コンストラクタの型パラメータ（型情報行に出力する）
        List<String> methodTypeParams = new ArrayList<>();

        for (ConstructorDeclaration ctor : constructors) {
            process1++;
            if (firstConstructorProcess1 == -1) {
                firstConstructorProcess1 = process1;
            }
            addConstructorRows(methodRows, fieldRows, filePathForMethod, clsName, ctor, process1,
                    MethodInfo.HYPHEN);
            collectMethodTypeParams(methodTypeParams, process1, ctor);
        }
        for (MethodDeclaration method : methods) {
            process1++;
            addMethodRows(methodRows, fieldRows, filePathForMethod, clsName, method, process1);
            collectMethodTypeParams(methodTypeParams, process1, method);
        }

        // --- 特殊行（定数行 → 型情報行の順） ---
        int representativeProcess1 = firstConstructorProcess1 != -1 ? firstConstructorProcess1 : 1;
        String representativeMethodName = "Constructor" + representativeProcess1;

        addConstantRows(methodRows, filePathForMethod, clsName, representativeMethodName,
                representativeProcess1, cls, cls.isInterface());
        addTypeInfoRows(methodRows, filePathForMethod, clsName, representativeMethodName,
                representativeProcess1, cu, cls,
                cls.isInterface() ? "INTERFACE" : "CLASS", methodTypeParams,
                cls.getExtendedTypes(), cls.getImplementedTypes());
    }

    // --- enum ---
    private void handleEnum(
            EnumDeclaration en,
            CompilationUnit cu,
            String fileName,
            String directoryPath,
            String filePathForMethod,
            List<MethodInfo.SourceFileRow> sourceFileRows,
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows) {

        addEnumClassRow(sourceFileRows, en, fileName, directoryPath);

        String enumName = en.getNameAsString();

        addFieldRows(fieldRows, filePathForMethod, enumName, en.getFields(), false);

        List<ConstructorDeclaration> enumConstructors = en.getConstructors();
        List<MethodDeclaration> enumMethods = en.getMethods();

        int process1 = 0;
        int firstConstructorProcess1 = -1;

        List<String> methodTypeParams = new ArrayList<>();

        for (ConstructorDeclaration ctor : enumConstructors) {
            process1++;
            if (firstConstructorProcess1 == -1) {
                firstConstructorProcess1 = process1;
            }
            addConstructorRows(methodRows, fieldRows, filePathForMethod, enumName, ctor, process1,
                    MethodInfo.HYPHEN);
            collectMethodTypeParams(methodTypeParams, process1, ctor);
        }
        for (MethodDeclaration method : enumMethods) {
            process1++;
            addMethodRows(methodRows, fieldRows, filePathForMethod, enumName, method, process1);
            collectMethodTypeParams(methodTypeParams, process1, method);
        }

        int representativeProcess1 = firstConstructorProcess1 != -1 ? firstConstructorProcess1 : 1;
        String representativeMethodName = "Constructor" + representativeProcess1;

        // --- 特殊行（enum行 → 定数行 → 型情報行の順） ---
        addEnumConstantRow(methodRows, filePathForMethod, enumName, representativeMethodName,
                representativeProcess1, en);
        addConstantRows(methodRows, filePathForMethod, enumName, representativeMethodName,
                representativeProcess1, en, false);
        addTypeInfoRows(methodRows, filePathForMethod, enumName, representativeMethodName,
                representativeProcess1, cu, en,
                "ENUM", methodTypeParams,
                new ArrayList<>(), en.getImplementedTypes());
    }

    // --- record（今回追加）---
    private void handleRecord(
            RecordDeclaration rec,
            CompilationUnit cu,
            String fileName,
            String directoryPath,
            String filePathForMethod,
            List<MethodInfo.SourceFileRow> sourceFileRows,
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows) {

        String recName = rec.getNameAsString();
        List<Parameter> components = new ArrayList<>(rec.getParameters());

        // 宣言されたコンストラクタ（通常・コンパクト）をソース上の出現順にまとめる
        List<BodyDeclaration<?>> declaredConstructors = new ArrayList<>();
        for (BodyDeclaration<?> member : rec.getMembers()) {
            if (member instanceof ConstructorDeclaration || member instanceof CompactConstructorDeclaration) {
                declaredConstructors.add(member);
            }
        }
        declaredConstructors.sort(Comparator.comparingLong(JavaAstParser::positionKey));

        boolean canonicalDeclared = isCanonicalConstructorDeclared(declaredConstructors, components);
        boolean synthesizeCanonical = !canonicalDeclared;

        addRecordClassRow(sourceFileRows, rec, fileName, directoryPath,
                declaredConstructors.size(), synthesizeCanonical, components.size());

        // 構成要素は暗黙的にfinalなフィールドとして扱う
        addRecordComponentFieldRows(fieldRows, filePathForMethod, recName, components);
        // record本体で宣言されたstaticフィールドは既存のフィールド行規則で出力する
        addFieldRows(fieldRows, filePathForMethod, recName, rec.getFields(), false);

        int process1 = 0;
        int firstConstructorProcess1 = -1;
        List<String> methodTypeParams = new ArrayList<>();

        for (BodyDeclaration<?> ctorMember : declaredConstructors) {
            process1++;
            if (firstConstructorProcess1 == -1) {
                firstConstructorProcess1 = process1;
            }
            if (ctorMember instanceof ConstructorDeclaration) {
                collectMethodTypeParams(methodTypeParams, process1, (ConstructorDeclaration) ctorMember);
            }
            if (ctorMember instanceof CompactConstructorDeclaration) {
                CompactConstructorDeclaration compact = (CompactConstructorDeclaration) ctorMember;
                // コンパクトコンストラクタ：本体の制御構造を出力し、引数行には構成要素を並べる
                writeRows(methodRows, fieldRows, filePathForMethod, recName,
                        "Constructor" + process1, process1,
                        new ArrayList<>(compact.getBody().getStatements()),
                        extractRole(compact.getJavadocComment()),
                        MethodInfo.HYPHEN,
                        MethodInfo.METHOD_TYPE_RECORD,
                        extractAccessModifier(compact.getModifiers()),
                        components);
            } else {
                addConstructorRows(methodRows, fieldRows, filePathForMethod, recName,
                        (ConstructorDeclaration) ctorMember, process1, MethodInfo.METHOD_TYPE_RECORD);
            }
        }

        if (synthesizeCanonical) {
            // 暗黙の正準コンストラクタ：ソースに存在しない合成行（引数行1行のみ）
            process1++;
            if (firstConstructorProcess1 == -1) {
                firstConstructorProcess1 = process1;
            }
            writeRows(methodRows, fieldRows, filePathForMethod, recName,
                    "Constructor" + process1, process1,
                    new ArrayList<>(),
                    MethodInfo.NO_ROLE_TEXT,
                    MethodInfo.HYPHEN,
                    MethodInfo.METHOD_TYPE_RECORD_IMPLICIT,
                    extractAccessModifier(rec.getModifiers()),
                    components);
        }

        for (MethodDeclaration method : rec.getMethods()) {
            process1++;
            addMethodRows(methodRows, fieldRows, filePathForMethod, recName, method, process1);
            collectMethodTypeParams(methodTypeParams, process1, method);
        }

        int representativeProcess1 = firstConstructorProcess1 != -1 ? firstConstructorProcess1 : 1;
        String representativeMethodName = "Constructor" + representativeProcess1;

        addConstantRows(methodRows, filePathForMethod, recName, representativeMethodName,
                representativeProcess1, rec, false);
        addTypeInfoRows(methodRows, filePathForMethod, recName, representativeMethodName,
                representativeProcess1, cu, rec,
                "RECORD", methodTypeParams,
                new ArrayList<>(), rec.getImplementedTypes());
    }

    /**
     * 正準コンストラクタが宣言されているかどうかを判定する。
     * ・コンパクトコンストラクタが宣言されている
     * ・引数の型の並びが、構成要素の型の並びと一致するコンストラクタが宣言されている
     */
    private boolean isCanonicalConstructorDeclared(
            List<BodyDeclaration<?>> declaredConstructors,
            List<Parameter> components) {

        List<String> componentTypes = components.stream()
                .map(Parameter::getTypeAsString)
                .collect(Collectors.toList());

        for (BodyDeclaration<?> member : declaredConstructors) {
            if (member instanceof CompactConstructorDeclaration) {
                return true;
            }
            ConstructorDeclaration ctor = (ConstructorDeclaration) member;
            List<String> paramTypes = ctor.getParameters().stream()
                    .map(Parameter::getTypeAsString)
                    .collect(Collectors.toList());
            if (paramTypes.equals(componentTypes)) {
                return true;
            }
        }
        return false;
    }

    private static long positionKey(Node node) {
        return node.getBegin()
                .map(p -> (long) p.line * 10000L + p.column)
                .orElse(Long.MAX_VALUE);
    }

    // ===================================================================
    // ソースファイルレベルの行
    // ===================================================================

    private void addClassRow(
            List<MethodInfo.SourceFileRow> sourceFileRows,
            ClassOrInterfaceDeclaration cls,
            String fileName,
            String directoryPath) {
        int methodCount = cls.getMethods().size() + cls.getConstructors().size();

        int variableCount = 0;
        int constantCount = 0;
        for (FieldDeclaration field : cls.getFields()) {
            // 1つの宣言に複数変数がまとめて書かれている場合（例: int a, b;）も宣言数ぶん個別にカウントする
            int varCountInDecl = field.getVariables().size();
            if (field.isFinal()) {
                constantCount += varCountInDecl;
            } else {
                variableCount += varCountInDecl;
            }
        }

        MethodInfo.SourceFileRow row = new MethodInfo.SourceFileRow();
        row.appName = config.getTargetAppName();
        row.fileName = fileName;
        row.directoryPath = directoryPath;
        row.className = cls.getNameAsString();
        row.importList = MethodInfo.HYPHEN;
        row.lineCount = -1;
        row.methodCount = methodCount;
        row.variableCount = variableCount;
        row.constantCount = constantCount;
        sourceFileRows.add(row);
    }

    // --- enum専用：クラス行に相当する行を組み立てる ---
    private void addEnumClassRow(
            List<MethodInfo.SourceFileRow> sourceFileRows,
            EnumDeclaration en,
            String fileName,
            String directoryPath) {
        int methodCount = en.getMethods().size() + en.getConstructors().size();

        int variableCount = 0;
        int constantCount = 0;
        for (FieldDeclaration field : en.getFields()) {
            int varCountInDecl = field.getVariables().size();
            if (field.isFinal()) {
                constantCount += varCountInDecl;
            } else {
                variableCount += varCountInDecl;
            }
        }
        // 列挙子自体（PENDING, COMPLETED, ...）も定数として数える
        constantCount += en.getEntries().size();

        MethodInfo.SourceFileRow row = new MethodInfo.SourceFileRow();
        row.appName = config.getTargetAppName();
        row.fileName = fileName;
        row.directoryPath = directoryPath;
        row.className = en.getNameAsString();
        row.importList = MethodInfo.HYPHEN;
        row.lineCount = -1;
        row.methodCount = methodCount;
        row.variableCount = variableCount;
        row.constantCount = constantCount;
        sourceFileRows.add(row);
    }

    // --- record専用：クラス行に相当する行を組み立てる ---
    // methodCount = 宣言メソッド数 ＋ 宣言コンストラクタ数 ＋ 合成する場合は1
    // constantCount = 構成要素の数（暗黙的にfinal） ＋ static finalフィールドの数
    private void addRecordClassRow(
            List<MethodInfo.SourceFileRow> sourceFileRows,
            RecordDeclaration rec,
            String fileName,
            String directoryPath,
            int declaredConstructorCount,
            boolean synthesizeCanonical,
            int componentCount) {

        int methodCount = rec.getMethods().size()
                + declaredConstructorCount
                + (synthesizeCanonical ? 1 : 0);

        int variableCount = 0;
        int constantCount = componentCount;
        for (FieldDeclaration field : rec.getFields()) {
            int varCountInDecl = field.getVariables().size();
            if (field.isFinal()) {
                constantCount += varCountInDecl;
            } else {
                variableCount += varCountInDecl;
            }
        }

        MethodInfo.SourceFileRow row = new MethodInfo.SourceFileRow();
        row.appName = config.getTargetAppName();
        row.fileName = fileName;
        row.directoryPath = directoryPath;
        row.className = rec.getNameAsString();
        row.importList = MethodInfo.HYPHEN;
        row.lineCount = -1;
        row.methodCount = methodCount;
        row.variableCount = variableCount;
        row.constantCount = constantCount;
        sourceFileRows.add(row);
    }

    // ===================================================================
    // メソッドレベルの行（構造行＋引数行）
    // ===================================================================

    private void addConstructorRows(
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows,
            String filePath,
            String className,
            ConstructorDeclaration ctor,
            int process1,
            String methodType) {
        String methodName = "Constructor" + process1;
        String returnType = MethodInfo.HYPHEN; // コンストラクタに戻り値の概念は無いため固定

        List<Modifier> modifiers = ctor.getModifiers();
        Optional<JavadocComment> javadoc = ctor.getJavadocComment();
        List<Parameter> params = ctor.getParameters();
        List<Statement> bodyStatements = new ArrayList<>(ctor.getBody().getStatements());

        String role = extractRole(javadoc);
        String accessModifier = extractAccessModifier(modifiers);

        writeRows(methodRows, fieldRows, filePath, className, methodName, process1, bodyStatements,
                role, returnType, methodType, accessModifier, params);
    }

    private void addMethodRows(
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows,
            String filePath,
            String className,
            MethodDeclaration method,
            int process1) {
        String methodName = method.getNameAsString();
        String returnType = method.getType().asString(); // TS版に合わせ生の型テキストをそのまま使う（void等）

        List<Modifier> modifiers = method.getModifiers();
        Optional<JavadocComment> javadoc = method.getJavadocComment();
        List<Parameter> params = method.getParameters();
        // abstract/interfaceのシグネチャのみのメソッドは本体を持たない
        List<Statement> bodyStatements = method.getBody()
                .map(BlockStmt::getStatements)
                .<List<Statement>>map(ArrayList::new)
                .orElseGet(ArrayList::new);

        List<String> flags = new ArrayList<>();
        if (method.isStatic())
            flags.add("静的");
        if (method.isAbstract())
            flags.add("抽象");
        // 【Java独自拡張】synchronized・finalはTSに無い概念だが、メソッドの重要な特性のため追加した
        if (method.isSynchronized())
            flags.add("synchronized");
        if (method.isFinal())
            flags.add("final");
        String methodType = flags.isEmpty() ? MethodInfo.HYPHEN : String.join("+", flags);

        String role = extractRole(javadoc);
        String accessModifier = extractAccessModifier(modifiers);

        writeRows(methodRows, fieldRows, filePath, className, methodName, process1, bodyStatements,
                role, returnType, methodType, accessModifier, params);
    }

    private String extractRole(Optional<JavadocComment> javadoc) {
        return javadoc.map(JavadocComment::toString)
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .orElse(MethodInfo.NO_ROLE_TEXT);
    }

    private String extractAccessModifier(List<Modifier> modifiers) {
        String modText = modifiers.stream()
                .map(m -> m.getKeyword().asString())
                .collect(Collectors.joining(" "))
                .trim();
        return modText.isEmpty() ? MethodInfo.HYPHEN : modText;
    }

    // --- 構造行＋引数専用行の共通組み立て処理（コンストラクタ・メソッド共通） ---
    private void writeRows(
            List<MethodInfo.MethodRow> methodRows,
            List<MethodInfo.FieldRow> fieldRows,
            String filePath,
            String className,
            String methodName,
            int process1,
            List<Statement> bodyStatements,
            String role,
            String returnType,
            String methodType,
            String accessModifier,
            List<Parameter> params) {
        List<StructureExtractor.StructureRow> structureRows = structureExtractor.buildStructureRows(bodyStatements,
                process1);

        for (StructureExtractor.StructureRow sr : structureRows) {
            MethodInfo.MethodRow row = new MethodInfo.MethodRow();
            row.filePath = filePath;
            row.className = className;
            row.methodName = methodName;
            row.processCoords = sr.coords;
            row.processContent = sr.content;
            row.role = role;
            row.returnType = returnType;
            row.methodType = methodType;
            row.accessModifier = accessModifier;
            row.args = buildEmptyArgs();
            methodRows.add(row);
        }

        // --- 引数専用行（処理2〜9はすべて0、処理内容="引数"） ---
        // 【修正4】引数の宣言テキストからコメントを除去する
        List<String> argTexts = params.stream().map(AstText::print).collect(Collectors.toList());

        int[] argCoords = new int[MethodInfo.MAX_NEST_DEPTH];
        argCoords[0] = process1;

        MethodInfo.MethodRow argRow = new MethodInfo.MethodRow();
        argRow.filePath = filePath;
        argRow.className = className;
        argRow.methodName = methodName;
        argRow.processCoords = argCoords;
        argRow.processContent = MethodInfo.ARGUMENT_ROW_CONTENT;
        argRow.role = role;
        argRow.returnType = returnType;
        argRow.methodType = methodType;
        argRow.accessModifier = accessModifier;
        argRow.args = buildArgsColumns(argTexts);
        methodRows.add(argRow);

        // 各引数について、検証アノテーション等をフィールドレベルCSVへ個別に記録する
        addParameterFieldRows(fieldRows, filePath, className, methodName, params);
    }

    // ===================================================================
    // 特殊行（enum行・定数行・型情報行）
    // ===================================================================

    // --- enum専用：列挙子の一覧を表す専用行 ---
    // 座標は [process1, -1, page, 0, ...] とし、process2=-1で通常の構造単位・
    // 引数専用行のどちらとも絶対に衝突しない値にする。
    // 列挙子が21件以上ある場合は、process3をページ番号（0始まり）として20件ずつ分割する。
    // 列挙子が0件の場合でも最低1行（全列ハイフン）は保証する。
    private void addEnumConstantRow(
            List<MethodInfo.MethodRow> methodRows,
            String filePath,
            String className,
            String methodName,
            int process1,
            EnumDeclaration en) {
        List<String> constantNames = en.getEntries().stream()
                .map(EnumConstantDeclaration::getNameAsString)
                .collect(Collectors.toList());

        addPagedSpecialRows(methodRows, filePath, className, methodName, process1,
                MethodInfo.ENUM_ROW_MARKER, MethodInfo.ENUM_ROW_CONTENT, constantNames, true);
    }

    /**
     * 定数行（process2=-2）。
     * 検証アノテーションの値に名前が現れた static final の整数定数だけを、
     * 宣言している型の行として出力する。
     * 値の数値化はCleaner側に委ね、ここでは宣言のテキスト（例: MAX_LEN = 255）を出力する。
     *
     * @param implicitStaticFinal interfaceのフィールドのように、暗黙にstatic finalとして扱う場合はtrue
     */
    private void addConstantRows(
            List<MethodInfo.MethodRow> methodRows,
            String filePath,
            String className,
            String methodName,
            int process1,
            TypeDeclaration<?> type,
            boolean implicitStaticFinal) {

        List<String> constantTexts = new ArrayList<>();

        for (FieldDeclaration field : type.getFields()) {
            boolean isStaticFinal = implicitStaticFinal || (field.isStatic() && field.isFinal());
            if (!isStaticFinal) {
                continue;
            }
            for (VariableDeclarator vd : field.getVariables()) {
                String name = vd.getNameAsString();
                if (!referencedConstantNames.contains(name)) {
                    continue;
                }
                Optional<Expression> initializer = vd.getInitializer();
                if (initializer.isEmpty() || !isIntegerLiteralExpression(initializer.get())) {
                    continue;
                }
                constantTexts.add(name + " = " + AstText.print(initializer.get()));
            }
        }

        if (constantTexts.isEmpty()) {
            return; // 出力対象が0件の型には出力しない
        }

        addPagedSpecialRows(methodRows, filePath, className, methodName, process1,
                MethodInfo.CONST_ROW_MARKER, MethodInfo.CONST_ROW_CONTENT, constantTexts, false);
    }

    /**
     * 型情報行（process2=-3）。
     * 定数参照・型の名前解決に必要な事実を出力する。
     * ・package / outer / extends / implements … 型名はソースの記述どおりとし、型引数は除去する。
     * ・kind … 型の種別（CLASS / INTERFACE / ENUM / RECORD）。宣言から確定できる事実。
     * ・typeparam … 型自身の型パラメータ（上限の記述を含む）。
     * ・methodtypeparam … メソッド・コンストラクタの型パラメータ（先頭の数値はそのメソッドのprocess1）。
     * いずれも推測は行わず、宣言に書かれていることだけを出力する。
     */
    private void addTypeInfoRows(
            List<MethodInfo.MethodRow> methodRows,
            String filePath,
            String className,
            String methodName,
            int process1,
            CompilationUnit cu,
            TypeDeclaration<?> type,
            String kind,
            List<String> methodTypeParams,
            List<ClassOrInterfaceType> extendedTypes,
            List<ClassOrInterfaceType> implementedTypes) {

        List<String> items = new ArrayList<>();

        String packageName = cu.getPackageDeclaration()
                .map(pd -> pd.getNameAsString())
                .orElse(MethodInfo.HYPHEN);
        items.add(MethodInfo.TYPE_INFO_PACKAGE + " " + packageName);

        outerTypeName(type).ifPresent(outer -> items.add(MethodInfo.TYPE_INFO_OUTER + " " + outer));

        items.add(MethodInfo.TYPE_INFO_KIND + " " + kind);

        if (type instanceof NodeWithTypeParameters) {
            for (TypeParameter tp : ((NodeWithTypeParameters<?>) type).getTypeParameters()) {
                items.add(MethodInfo.TYPE_INFO_TYPE_PARAM + " " + AstText.printTrimmed(tp));
            }
        }
        items.addAll(methodTypeParams);

        for (ClassOrInterfaceType t : extendedTypes) {
            items.add(MethodInfo.TYPE_INFO_EXTENDS + " " + typeNameWithoutArgs(t));
        }
        for (ClassOrInterfaceType t : implementedTypes) {
            items.add(MethodInfo.TYPE_INFO_IMPLEMENTS + " " + typeNameWithoutArgs(t));
        }

        addPagedSpecialRows(methodRows, filePath, className, methodName, process1,
                MethodInfo.TYPE_ROW_MARKER, MethodInfo.TYPE_ROW_CONTENT, items, true);
    }

    /**
     * 特殊行の共通組み立て処理。
     * 座標は [process1, marker, page, 0, ...] とし、21件以上はprocess3でページ分割する。
     *
     * @param guaranteeOneRow 要素が0件でも1行（全列ハイフン）を出力する場合はtrue
     */
    private void addPagedSpecialRows(
            List<MethodInfo.MethodRow> methodRows,
            String filePath,
            String className,
            String methodName,
            int process1,
            int marker,
            String processContent,
            List<String> items,
            boolean guaranteeOneRow) {

        if (items.isEmpty() && !guaranteeOneRow) {
            return;
        }

        int totalChunks = items.isEmpty()
                ? 1
                : (int) Math.ceil(items.size() / (double) MethodInfo.MAX_ARG_COLUMNS);

        for (int page = 0; page < totalChunks; page++) {
            int fromIndex = page * MethodInfo.MAX_ARG_COLUMNS;
            int toIndex = Math.min(fromIndex + MethodInfo.MAX_ARG_COLUMNS, items.size());
            List<String> chunk = items.isEmpty()
                    ? new ArrayList<>()
                    : new ArrayList<>(items.subList(fromIndex, toIndex));

            int[] coords = new int[MethodInfo.MAX_NEST_DEPTH];
            coords[0] = process1;
            coords[1] = marker; // 行種別のマーカー
            coords[2] = page; // 20件を超える場合のページ番号（0始まり）

            MethodInfo.MethodRow row = new MethodInfo.MethodRow();
            row.filePath = filePath;
            row.className = className;
            row.methodName = methodName;
            row.processCoords = coords;
            row.processContent = processContent;
            row.role = MethodInfo.NO_ROLE_TEXT;
            row.returnType = MethodInfo.HYPHEN;
            row.methodType = MethodInfo.HYPHEN;
            row.accessModifier = MethodInfo.HYPHEN;
            row.args = buildArgsColumns(chunk);
            methodRows.add(row);
        }
    }

    /**
     * メソッド・コンストラクタの型パラメータを、型情報行の項目として集める。
     * 形式は "methodtypeparam <process1> <宣言の記述>"。process1 でメソッド行と結合できる。
     */
    private void collectMethodTypeParams(
            List<String> out, int process1, NodeWithTypeParameters<?> node) {
        for (TypeParameter tp : node.getTypeParameters()) {
            out.add(MethodInfo.TYPE_INFO_METHOD_TYPE_PARAM + " " + process1 + " " + AstText.printTrimmed(tp));
        }
    }

    /** 直近の外側の型の単純名（ネストした型・ローカルの型のみ） */
    private Optional<String> outerTypeName(TypeDeclaration<?> type) {
        Optional<Node> parent = type.getParentNode();
        while (parent.isPresent()) {
            Node node = parent.get();
            if (node instanceof TypeDeclaration) {
                return Optional.of(((TypeDeclaration<?>) node).getNameAsString());
            }
            parent = node.getParentNode();
        }
        return Optional.empty();
    }

    /** 型名から型引数を除去する（extends Base&lt;T&gt; → Base）。修飾付きの記述はそのまま保持する。 */
    private String typeNameWithoutArgs(ClassOrInterfaceType type) {
        String text = AstText.print(type);
        int lt = text.indexOf('<');
        if (lt >= 0) {
            text = text.substring(0, lt);
        }
        return text.trim();
    }

    // ===================================================================
    // フィールドレベルの行
    // ===================================================================

    // --- クラス/enum/recordのフィールドをフィールドレベルCSVへ記録する ---
    // 1つの宣言に複数変数がまとめて書かれている場合（例: int a, b;）も宣言数ぶん個別に記録する
    // interfaceのフィールドは、修飾子が無くても暗黙にpublic static finalのため、
    // interfaceMember=true の場合は isStatic・isFinal を1とする（accessModifierはソースの記述どおり）
    private void addFieldRows(
            List<MethodInfo.FieldRow> fieldRows,
            String filePath,
            String className,
            List<FieldDeclaration> fields,
            boolean interfaceMember) {
        for (FieldDeclaration field : fields) {
            List<AnnotationExpr> annotations = field.getAnnotations();
            boolean isFinal = field.isFinal() || interfaceMember;
            boolean isStatic = field.isStatic() || interfaceMember;
            String accessModifier = extractAccessModifier(field.getModifiers());
            for (VariableDeclarator vd : field.getVariables()) {
                fieldRows.add(buildFieldRow(
                        filePath, className, null, "field",
                        vd.getNameAsString(), vd.getTypeAsString(), isFinal, isStatic, accessModifier,
                        annotations));
            }
        }
    }

    // --- record専用：構成要素をフィールド行として記録する（暗黙的にfinal）---
    private void addRecordComponentFieldRows(
            List<MethodInfo.FieldRow> fieldRows,
            String filePath,
            String className,
            List<Parameter> components) {
        for (Parameter component : components) {
            fieldRows.add(buildFieldRow(
                    filePath, className, null, "field",
                    component.getNameAsString(), component.getTypeAsString(), true,
                    false, MethodInfo.HYPHEN,
                    component.getAnnotations()));
        }
    }

    // --- メソッド/コンストラクタの引数をフィールドレベルCSVへ記録する ---
    private void addParameterFieldRows(
            List<MethodInfo.FieldRow> fieldRows,
            String filePath,
            String className,
            String methodName,
            List<Parameter> params) {
        for (Parameter param : params) {
            fieldRows.add(buildFieldRow(
                    filePath, className, methodName, "parameter",
                    param.getNameAsString(), param.getTypeAsString(), param.isFinal(),
                    false, MethodInfo.HYPHEN,
                    param.getAnnotations()));
        }
    }

    private MethodInfo.FieldRow buildFieldRow(
            String filePath, String className, String methodName, String kind,
            String name, String type, boolean isFinal, boolean isStatic, String accessModifier,
            List<AnnotationExpr> annotations) {
        MethodInfo.FieldRow row = new MethodInfo.FieldRow();
        row.filePath = filePath;
        row.className = className;
        row.methodName = methodName;
        row.fieldKind = kind;
        row.fieldName = name;
        row.fieldType = type;
        row.isFinal = isFinal;
        row.isStatic = isStatic;
        row.accessModifier = accessModifier;
        row.validationMin = extractAnnotationBound(annotations, "min");
        row.validationMax = extractAnnotationBound(annotations, "max");
        row.nullable = extractNullable(annotations);
        // 【修正4】アノテーションに含まれるコメントを除去する
        row.rawAnnotations = annotations.isEmpty()
                ? MethodInfo.HYPHEN
                : annotations.stream().map(AstText::print).collect(Collectors.joining(" "));
        return row;
    }

    // ===================================================================
    // 境界値の抽出（修正3）
    // ===================================================================

    /**
     * 【取れれば実値、取れなければ-1】
     * ・@Min(1) / @Min(value = 1, message = "…") の両形式に対応する
     * ・@Size(min = , max = ) に対応する
     * ・L接尾辞、_区切り、16進数・8進数・2進数、単項マイナスを扱う
     * ・定数参照・演算式は解決せず -1 とする（解決はCleanerが行う）
     * ・修飾付きの名前（@jakarta.validation.constraints.Min）にも対応する
     */
    private long extractAnnotationBound(List<AnnotationExpr> annotations, String bound) {
        for (AnnotationExpr ann : annotations) {
            String name = simpleName(ann.getNameAsString());

            if (bound.equals("min") && name.equals("Min")) {
                Expression value = annotationValue(ann, "value");
                if (value != null) {
                    return literalToLong(value);
                }
            }
            if (bound.equals("max") && name.equals("Max")) {
                Expression value = annotationValue(ann, "value");
                if (value != null) {
                    return literalToLong(value);
                }
            }
            if (name.equals("Size")) {
                Expression value = annotationValue(ann, bound);
                if (value != null) {
                    return literalToLong(value);
                }
            }
        }
        return -1;
    }

    /** 指定した属性名の値を返す。単一値形式は "value" として扱う。無ければnull。 */
    private Expression annotationValue(AnnotationExpr ann, String attributeName) {
        if (ann.isSingleMemberAnnotationExpr()) {
            return attributeName.equals("value")
                    ? ann.asSingleMemberAnnotationExpr().getMemberValue()
                    : null;
        }
        if (ann.isNormalAnnotationExpr()) {
            for (MemberValuePair pair : ann.asNormalAnnotationExpr().getPairs()) {
                if (pair.getNameAsString().equals(attributeName)) {
                    return pair.getValue();
                }
            }
        }
        return null;
    }

    /** 整数リテラル（単項マイナス付きを含む）であれば数値を返す。それ以外は -1。 */
    private long literalToLong(Expression expr) {
        boolean negative = false;
        Expression e = expr;

        while (e != null && e.isUnaryExpr()) {
            UnaryExpr unary = e.asUnaryExpr();
            if (unary.getOperator() == UnaryExpr.Operator.MINUS) {
                negative = !negative;
                e = unary.getExpression();
            } else if (unary.getOperator() == UnaryExpr.Operator.PLUS) {
                e = unary.getExpression();
            } else {
                return -1;
            }
        }
        if (e == null) {
            return -1;
        }

        String raw;
        if (e.isIntegerLiteralExpr()) {
            raw = e.asIntegerLiteralExpr().getValue();
        } else if (e.isLongLiteralExpr()) {
            raw = e.asLongLiteralExpr().getValue();
        } else {
            return -1;
        }

        Long parsed = parseJavaIntegerLiteral(raw);
        if (parsed == null) {
            return -1;
        }
        return negative ? -parsed : parsed;
    }

    /** 整数リテラル（単項マイナス・プラス付きを含む）かどうか */
    private boolean isIntegerLiteralExpression(Expression expr) {
        Expression e = unwrapSign(expr);
        if (e == null) {
            return false;
        }
        return e.isIntegerLiteralExpr() || e.isLongLiteralExpr();
    }

    /** 単項の +/- を剥がす。それ以外の単項演算子の場合はnullを返す。 */
    private Expression unwrapSign(Expression expr) {
        Expression e = expr;
        while (e != null && e.isUnaryExpr()) {
            UnaryExpr unary = e.asUnaryExpr();
            UnaryExpr.Operator op = unary.getOperator();
            if (op == UnaryExpr.Operator.MINUS || op == UnaryExpr.Operator.PLUS) {
                e = unary.getExpression();
            } else {
                return null;
            }
        }
        return e;
    }

    /**
     * Javaの整数リテラル表記を数値に変換する。
     * L接尾辞、_区切り、16進数（0x）・8進数（0）・2進数（0b）に対応する。
     * 変換できない場合はnullを返す。
     */
    private Long parseJavaIntegerLiteral(String raw) {
        if (raw == null) {
            return null;
        }
        String text = raw.trim().replace("_", "");
        if (text.isEmpty()) {
            return null;
        }
        if (text.endsWith("L") || text.endsWith("l")) {
            text = text.substring(0, text.length() - 1);
        }
        if (text.isEmpty()) {
            return null;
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

        try {
            return Long.parseLong(text, radix);
        } catch (NumberFormatException e) {
            try {
                // 0xFFFFFFFFFFFFFFFF のような符号なし表記への保険
                return Long.parseUnsignedLong(text, radix);
            } catch (NumberFormatException e2) {
                return null;
            }
        }
    }

    // 【取れれば実値、取れなければ-1】NotNull系の有無から判定する
    private int extractNullable(List<AnnotationExpr> annotations) {
        for (AnnotationExpr ann : annotations) {
            String name = simpleName(ann.getNameAsString());
            if (name.equals("NotNull") || name.equals("NotBlank") || name.equals("NotEmpty")) {
                return 0; // 明示的にnullable不可
            }
            if (name.equals("Nullable")) {
                return 1; // 明示的にnullable可
            }
        }
        return -1; // 判定不能
    }

    /** 修飾付きの名前から単純名を取り出す（jakarta.validation.constraints.Min → Min） */
    private String simpleName(String name) {
        int lastDot = name.lastIndexOf('.');
        return lastDot >= 0 ? name.substring(lastDot + 1) : name;
    }

    // ===================================================================
    // 共通のユーティリティ
    // ===================================================================

    private String[] buildEmptyArgs() {
        String[] arr = new String[MethodInfo.MAX_ARG_COLUMNS];
        java.util.Arrays.fill(arr, MethodInfo.HYPHEN);
        return arr;
    }

    private String[] buildArgsColumns(List<String> argTexts) {
        String[] cols = buildEmptyArgs();
        for (int i = 0; i < argTexts.size() && i < MethodInfo.MAX_ARG_COLUMNS; i++) {
            cols[i] = argTexts.get(i);
        }
        return cols;
    }

    // process1=0：ファイル全体に型宣言が無い場合の代表行
    private MethodInfo.MethodRow buildEmptyFileRow(String filePath, String fileName) {
        MethodInfo.MethodRow row = new MethodInfo.MethodRow();
        row.filePath = filePath;
        row.className = fileName;
        row.methodName = MethodInfo.HYPHEN;
        row.processCoords = new int[MethodInfo.MAX_NEST_DEPTH]; // 全て0（process1も0）
        row.processContent = "";
        row.role = MethodInfo.NO_ROLE_TEXT;
        row.returnType = MethodInfo.HYPHEN;
        row.methodType = MethodInfo.HYPHEN;
        row.accessModifier = MethodInfo.HYPHEN;
        row.args = buildEmptyArgs();
        return row;
    }

    // 【v1での実際の不具合を踏まえた対応】TARGET_APP_DIRからの相対パス算出は、単純な文字列置換ではなく
    // Path#relativize()を使う。Windows環境でconfig側がスラッシュ表記、Path#toString()の結果が
    // バックスラッシュに正規化される場合の不一致（過去に実際にエラーとなった）を避けるため。
    private String relativizePath(Path fullPath) {
        try {
            Path base = Paths.get(config.getTargetAppDir()).toAbsolutePath().normalize();
            Path target = fullPath.toAbsolutePath().normalize();
            Path relative = base.relativize(target);
            return "./" + relative.toString().replace(java.io.File.separator, "/");
        } catch (Exception e) {
            System.err.println("相対パス算出に失敗したため絶対パスを使用します: " + fullPath + " - " + e.getMessage());
            return fullPath.toString();
        }
    }
}
