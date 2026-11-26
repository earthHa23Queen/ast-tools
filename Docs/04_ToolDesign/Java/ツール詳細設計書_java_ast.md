# ツール詳細設計書

- システム名：AST-TOOLS
- ツール名：java_ast
- 作成日：2026-08-13
- 更新日：2026-11-06（実装に合わせて全面改訂。`Docs/99_karioky/JavaAST修正内容.md` の内容を反映）
- 対応言語：実行環境 Java 17／解析対象 Java 21構文
- 配置場所：Java/java_ast/
- Maven座標：com.ast_tool:java-ast-v2:2.0.0

---

## 1. 概要

### 1.1 目的

指定されたJavaソースディレクトリを再帰的に解析し、ソースファイル、メソッド・制御構造、フィールド・引数の情報を3種類のCSVへ出力する。後続の`java_ast_cleaner`およびSQLite処理が、Javaソースを直接再解析せずに構造化データとして利用できる状態を作る。

対象とする型宣言は、クラス・interface・enum・recordの4種類とする。ネストした型・ローカルの型も個別の型として扱う。

本ツールは「ソースから確定できる事実の出力」に限定する。定数参照の名前解決は行わず、解決に必要な事実（型情報行・定数行）の出力にとどめる。解決は後段の`java_ast_cleaner`が行う。

### 1.2 処理の全体像

```text
トップConfigを読み込む
    ↓
解析対象ディレクトリから.javaファイルを再帰検索
    ├─ 絶対パスに test ディレクトリを含むファイルを除外
    └─ パス順にソート
    ↓
フェーズ1：全ファイルのパースと識別子名の収集
    ├─ JavaParser（Java 21）でCompilationUnitへ変換して保持
    └─ @Min・@Max・@Size の値に字句として現れる識別子名を収集
    ↓
フェーズ2：ファイルごとの行の生成
    ├─ クラス外(-)行・クラス行（ソースファイルレベル）
    ├─ 構造行・引数行・特殊行（メソッドレベル）
    │    特殊行 = enum行・定数行・型情報行
    └─ フィールド行・引数行（フィールドレベル）
    ↓
共通outputDirへBOM無しUTF-8 CSVを出力
    ├─ ast_source_file_level.csv
    ├─ ast_method_level.csv
    └─ ast_field_level.csv
```

### 1.3 実行タイミング

対象アプリケーションのソース状態をテスト仕様生成用データへ反映するときに実行する。`java_ast_cleaner`より先に実行する。

```text
Javaソース更新
    ↓
java_ast実行
    ↓
java_ast_cleaner実行
    ↓
SQLite取込・テスト仕様生成
```

### 1.4 ビルド・実行方法

```bash
cd Java/java_ast
mvn clean package
java -jar target/java-ast-v2-2.0.0-with-dependencies.jar
```

`Main`は第1引数をConfigパスとして使用し、引数省略時は`../config.json`を参照する。`Java/java_ast`で引数を省略して実行すると、トップConfig（`Java/config.json`）を読み込む。

---

## 2. ディレクトリ構成

```text
Java/
├── config.json                         ← Java配下3ツールの共通設定
├── results/                            ← AST・Cleaner共通出力先
└── java_ast/
    ├── pom.xml
    ├── exec.md                         ← ビルド・実行コマンドのメモ
    └── src/main/java/com/ast_tool/
        ├── Main.java                   ← エントリポイント
        ├── AppConfig.java              ← Config読込・パス解決
        ├── model/
        │   └── MethodInfo.java         ← 3種類のCSV行モデル・固定値
        ├── output/
        │   └── CsvOutput.java          ← CSV組立・出力
        └── parser/
            ├── JavaAstParser.java      ← Javaソース解析・行モデル生成
            ├── StructureExtractor.java ← 制御構造の階層抽出
            └── AstText.java            ← コメントを除いたテキスト化
```

`target/`および`dependency-reduced-pom.xml`はMaven生成物であり、設計対象のソース構成には含めない。

---

## 3. 設定仕様

### 3.1 使用設定

| 設定名 | 型 | 必須 | 説明 |
|---|---|---:|---|
| `targetAppDir` | string | ○ | 解析対象Javaソースのルートディレクトリ |
| `targetAppName` | string | ○ | CSVの`appName`へ設定するアプリケーション名 |
| `outputDir` | string | ○ | ASTとCleanerが共用するCSV出力ディレクトリ |
| `sourceFileCsvFilename` | string | － | ソースファイルレベルCSV名。未指定時`ast_source_file_level.csv` |
| `methodCsvFilename` | string | － | メソッドレベルCSV名。未指定時`ast_method_level.csv` |
| `fieldCsvFilename` | string | － | フィールドレベルCSV名。未指定時`ast_field_level.csv` |

### 3.2 共通Config例

```json
{
    "language": "java",
    "qualityLevel": 9,
    "dtoExpandDepth": 3,
    "outputDir": "./results",
    "targetAppDir": "YOUR-APP-PATH",
    "targetAppName": "YOUR-APP-NAME",

    "sourceFileCsvFilename": "ast_source_file_level.csv",
    "methodCsvFilename": "ast_method_level.csv",
    "fieldCsvFilename": "ast_field_level.csv",
    "sourceFileCsv": "ast_source_file_level.csv",
    "methodCsv": "ast_method_level.csv",
    "fieldCsv": "ast_field_level.csv",
    "langDataModelsCsv": "../Docs/10_DataMaster/lang_data_models.csv",

    "annotationConfigJson": "./java_ast_cleaner/annotation_config.json"
}
```

`AppConfig`で使用しない項目（`language`・`qualityLevel`・`dtoExpandDepth`・Cleaner用の項目など）は無視する。`targetAppDir`と`outputDir`の相対パスは、Configファイルが存在するディレクトリを基準に絶対パスへ解決する。絶対パスの場合は正規化のみを行う。

---

## 4. クラス・データモデル定義

### 4.1 `AppConfig`

| フィールド | 型 | 説明 |
|---|---|---|
| `targetAppDir` | String | 解析対象ディレクトリ |
| `targetAppName` | String | 対象アプリケーション名 |
| `outputDir` | String | 共通出力ディレクトリ |
| `sourceFileCsvFilename` | String | ソースファイルCSV名 |
| `methodCsvFilename` | String | メソッドCSV名 |
| `fieldCsvFilename` | String | フィールドCSV名 |

### 4.2 `MethodInfo.SourceFileRow`

| フィールド | 型 | 説明 |
|---|---|---|
| `appName` | String | Configの対象アプリケーション名 |
| `fileName` | String | 拡張子を含むJavaファイル名 |
| `directoryPath` | String | `targetAppDir`からの相対ディレクトリ |
| `className` | String | 型の単純名。クラス外(-)行は`-` |
| `importList` | String | import宣言を` / `で連結。クラス行は`-` |
| `lineCount` | int | CompilationUnitの終わりの位置の行番号。クラス行は`-1` |
| `methodCount` | int | 宣言されたメソッド＋コンストラクタの数 |
| `variableCount` | int | `final`が書かれていないフィールドの変数の数 |
| `constantCount` | int | `final`が書かれたフィールドの変数の数（enumは列挙子、recordは構成要素を加算） |

### 4.3 `MethodInfo.MethodRow`

| フィールド | 型 | 説明 |
|---|---|---|
| `filePath` | String | `targetAppDir`からの相対ファイルパス |
| `className` | String | 所属する型の単純名。空ファイル行は拡張子付きファイル名 |
| `methodName` | String | メソッド名。コンストラクタは`Constructor{process1}` |
| `processCoords` | int[9] | `process1`～`process9`の座標 |
| `processContent` | String | 行の中身（制御構造・`引数`・`enum`・`const`・`type`・空文字） |
| `role` | String | Javadoc全文。未記載時`記載なし` |
| `returnType` | String | JavaParserの型の文字列。コンストラクタは`-` |
| `methodType` | String | メソッドの性質の固定値の組合せ |
| `accessModifier` | String | 修飾子のキーワードを空白区切りで連結。該当なしは`-` |
| `args` | String[20] | 行の種類ごとの要素。未使用列は`-` |

### 4.4 `MethodInfo.FieldRow`

| フィールド | 型 | 説明 |
|---|---|---|
| `filePath` | String | 相対ファイルパス |
| `className` | String | 所属する型の単純名 |
| `methodName` | String | 引数の所属メソッド。フィールド行はnull（CSVでは空文字） |
| `fieldKind` | String | `field`または`parameter` |
| `fieldName` | String | フィールド・引数・構成要素の名前 |
| `fieldType` | String | JavaParserの型の文字列 |
| `isFinal` | boolean | finalかどうか |
| `isStatic` | boolean | staticかどうか |
| `accessModifier` | String | フィールドの修飾子のキーワード。該当なしは`-` |
| `validationMin` | long | 下限の境界値。取得できなければ`-1` |
| `validationMax` | long | 上限の境界値。取得できなければ`-1` |
| `nullable` | int | `0`:非null、`1`:nullable、`-1`:判定不能 |
| `rawAnnotations` | String | アノテーション全文。未指定は`-` |

### 4.5 `StructureExtractor.StructureRow`

| フィールド | 型 | 説明 |
|---|---|---|
| `coords` | int[9] | 処理階層座標 |
| `content` | String | 制御構造を表すテキスト（コメント除去済み） |

### 4.6 固定値（`MethodInfo`の定数）

| 定数 | 値 | 用途 |
|---|---|---|
| `MAX_NEST_DEPTH` | `9` | 座標の列数（`process1`～`process9`） |
| `MAX_ARG_COLUMNS` | `20` | arg列の数。特殊行のページ分割の単位 |
| `ARGUMENT_ROW_CONTENT` | `引数` | 引数行の`processContent` |
| `NO_ROLE_TEXT` | `記載なし` | Javadocが無いとき・特殊行の`role` |
| `HYPHEN` | `-` | 該当なし |
| `ENUM_ROW_CONTENT` / `ENUM_ROW_MARKER` | `enum` / `-1` | enum行の`processContent` / `process2` |
| `CONST_ROW_CONTENT` / `CONST_ROW_MARKER` | `const` / `-2` | 定数行の`processContent` / `process2` |
| `TYPE_ROW_CONTENT` / `TYPE_ROW_MARKER` | `type` / `-3` | 型情報行の`processContent` / `process2` |
| `METHOD_TYPE_RECORD` | `record` | record内の宣言されたコンストラクタの`methodType` |
| `METHOD_TYPE_RECORD_IMPLICIT` | `record+暗黙` | 暗黙の正準コンストラクタの合成行の`methodType` |
| `TYPE_INFO_PACKAGE` | `package` | 型情報行のキーワード |
| `TYPE_INFO_OUTER` | `outer` | 型情報行のキーワード |
| `TYPE_INFO_KIND` | `kind` | 型情報行のキーワード |
| `TYPE_INFO_TYPE_PARAM` | `typeparam` | 型情報行のキーワード |
| `TYPE_INFO_METHOD_TYPE_PARAM` | `methodtypeparam` | 型情報行のキーワード |
| `TYPE_INFO_EXTENDS` | `extends` | 型情報行のキーワード |
| `TYPE_INFO_IMPLEMENTS` | `implements` | 型情報行のキーワード |

---

## 5. 各ファイルの処理仕様

### 5.1 `Main.java`

**目的：** Configを読み込み、AST解析全体を起動する。

**入力：** 第1コマンドライン引数のConfigパス。

**出力：** 標準出力の`Success!!!!`または`Error......`。

**処理フロー：**

1. 第1引数、または既定値`../config.json`をConfigパスとする。
2. `AppConfig.load`で設定を読み込む。失敗した場合は標準エラーへ`Config読み込みエラー: <内容>`、標準出力へ`Error......`を出力して終了する。
3. `JavaAstParser.execParse`を実行する。
4. boolean結果に応じて完了メッセージを出力する。

### 5.2 `AppConfig.java`

**目的：** トップConfigからAST用設定を取得する。

**入力：** JSONファイルパス。

**出力：** パス解決済み`AppConfig`。

**処理仕様：**

1. Configパスを絶対パス化・正規化する。
2. JacksonでJSONをデシリアライズする。
3. ASTが使用しない共通Config項目は無視する。
4. `targetAppDir`と`outputDir`の相対パスをConfig配置ディレクトリ基準で解決する。
5. CSV名が未指定の場合はgetterで既定名を返す。

### 5.3 `JavaAstParser.java`

**目的：** Javaソースを解析し、3種類の行モデルを生成する。

**入力：** `AppConfig`、解析対象`.java`ファイル群。

**出力：** `SourceFileRow`、`MethodRow`、`FieldRow`のリスト。

#### 5.3.1 対象ファイルの選択

1. JavaParserの言語レベルを`JAVA_21`に設定する。
2. `targetAppDir`を再帰走査する。
3. 通常ファイルかつ`.java`で終わるファイルだけを選択する。
4. 絶対パスのどこかに`test`という名前のディレクトリがあるファイル（パス全体の文字列に「区切り＋`test`＋区切り」を含むもの）を除外する。
5. パス順にソートする。

#### 5.3.2 フェーズ1：パースと識別子名の収集

1. ファイルごとにファイル名を標準出力へ出し、`CompilationUnit`へパースして保持する。
2. ファイルの中のすべての`@Min`・`@Max`・`@Size`（修飾付きの名前を含む）について、属性の値（単一値形式・名前付き形式の両方）に字句として現れる識別子名を収集する。

| 値の式 | 収集する名前 |
|---|---|
| `MAX` | `MAX` |
| `-MAX`・`+MAX` | `MAX` |
| `X.MAX`、`a.b.X.MAX` | `MAX`（最後の識別子） |
| 整数リテラル、上記以外の式 | 収集しない |

- 収集は名前の字句一致のみで行い、名前の解決は行わない。そのため、実際には参照されていない同名の定数も、フェーズ2で定数行として出力されることがある。
- 定数の宣言と参照が別ファイルにあり得るため、全ファイルの収集を終えてからフェーズ2に進む。
- パースに失敗したファイルは`Parse Error`を出力してスキップし、後続ファイルを続行する。

#### 5.3.3 フェーズ2：ファイルごとの行の生成

1. クラス外(-)行を1行生成する（ソースファイルレベル）。
2. ファイル内の型宣言を、次の順で処理する。
   1. クラス・interface（`ClassOrInterfaceDeclaration`。`findAll`の順）
   2. enum（`EnumDeclaration`）
   3. record（`RecordDeclaration`）
3. 型宣言が1つも無いファイルは、空ファイル行を1行生成する（メソッドレベル）。
4. 行の組み立てに失敗したファイルは`Build Error`を出力してスキップし、後続ファイルを続行する。
5. 全ファイル処理後に3種類のCSVを出力する。

#### 5.3.4 1つの型の処理

1つの型について、次の順で行を生成する。

1. クラス行（ソースファイルレベル）
2. フィールド行（フィールドレベル）。recordは構成要素のフィールド行の後に、本体で宣言されたフィールドのフィールド行を続ける。
3. コンストラクタ・メソッドごとの構造行と引数行（メソッドレベル）、引数のフィールド行（フィールドレベル）
4. 特殊行（メソッドレベル）

`process1`の採番は1から始め、次の順とする。

| 型 | 採番の順 |
|---|---|
| クラス・interface・enum | 宣言されたコンストラクタ（`getConstructors()`の順）→ 宣言されたメソッド（`getMethods()`の順） |
| record | 宣言されたコンストラクタ（コンパクトコンストラクタを含む。ソース上の出現順）→ 暗黙の正準コンストラクタの合成行（合成する場合のみ）→ 宣言されたメソッド |

特殊行は、型の行群の末尾に次の順で出力する。

| 型 | 特殊行の順 |
|---|---|
| クラス・interface・record | 定数行 → 型情報行 |
| enum | enum行 → 定数行 → 型情報行 |

特殊行の`methodName`・`process1`は、最初のコンストラクタの`process1`（コンストラクタが無い型は`1`）を代表値とし、`methodName`は`Constructor{代表値}`とする。コンストラクタが無い型では、`process1=1`が最初のメソッドの`process1`と同じ番号になる。特殊行は`process2`の負の値で区別する。

#### 5.3.5 recordの扱い

| 対象 | 出力 |
|---|---|
| 構成要素 | フィールド行（`fieldKind=field`・`isFinal=1`・`isStatic=0`・`accessModifier=-`） |
| 宣言されたコンストラクタ | 既存のコンストラクタ行の規則で出力する。`methodType`は`record` |
| コンパクトコンストラクタ | 本体の制御構造を構造行として出力し、引数行には構成要素を宣言順に出力する。`methodType`は`record` |
| 暗黙の正準コンストラクタ | 正準コンストラクタが宣言されていない場合のみ、引数行1行だけを合成する |
| アクセサメソッド | 言語仕様から解釈できるため、行を合成しない |

正準コンストラクタが宣言されているかどうかは、次のいずれかを満たすかで判定する。

- コンパクトコンストラクタが宣言されている。
- 引数の型の文字列の並びが、構成要素の型の文字列の並びと一致するコンストラクタが宣言されている。

暗黙の正準コンストラクタの合成行は、次の値とする。

| 列 | 値 |
|---|---|
| methodName | `Constructor{process1}` |
| process2〜9 | `0` |
| processContent | `引数` |
| role | `記載なし` |
| returnType | `-` |
| methodType | `record+暗黙` |
| accessModifier | record宣言の修飾子 |
| arg1〜20 | 構成要素の宣言テキスト（アノテーション込み）を宣言順に格納する |

コンパクトコンストラクタと合成行の構成要素は、フィールドレベルにも`parameter`行として出力する（`methodName`は`Constructor{process1}`）。field_levelには位置の情報が無いため、構成要素の順序はmethod_levelのarg列の番号で確定する。

#### 5.3.6 定数行

次の条件をすべて満たすフィールドを、宣言している型の定数行として出力する。

- staticとfinalの両方が書かれている。interfaceのフィールドは、暗黙のstatic finalとして扱う。
- 初期化式が整数リテラル（`int`・`long`）、または単項の`-`・`+`が付いた整数リテラルである。
- フィールド名が、フェーズ1で収集した識別子名に含まれる。

arg列には`名前 = 初期化式`（初期化式はソースの表記どおり、コメント除去）を格納する。数値化は後段（Cleaner）に委ねる。出力対象が0件の型には出力しない。

#### 5.3.7 型情報行

すべての型について、名前の解決に必要な型の情報を出力する。arg列には次の要素を、この順で格納する。

| 順序 | 要素 | 書式 | 出力条件 |
|---|---|---|---|
| 1 | パッケージ | `package a.b`（パッケージ宣言が無い場合は`package -`） | 常に出力 |
| 2 | 外側の型 | `outer Foo`（親をたどって最初に見つかる型宣言の単純名） | ネストした型・ローカルの型のみ |
| 3 | 型の種別 | `kind CLASS`・`kind INTERFACE`・`kind ENUM`・`kind RECORD` | 常に出力 |
| 4 | 型の型パラメータ | `typeparam T`・`typeparam T extends Number`（宣言の記述のまま、コメント除去） | 型パラメータがある場合、1件につき1要素 |
| 5 | メソッド・コンストラクタの型パラメータ | `methodtypeparam {process1} {宣言の記述}`（例：`methodtypeparam 3 T extends Number`） | 型パラメータがある場合、1件につき1要素。`process1`でメソッド行と結合できる |
| 6 | 上位のクラス・上位のinterface | `extends Base` | クラス・interfaceにextendsがある場合、1件につき1要素。interfaceの`extends`は上位のinterfaceを表す |
| 7 | 実装したinterface | `implements Const` | implementsがある場合、1件につき1要素 |

- `extends`・`implements`の型名はソースの記述どおり（修飾付きで書かれていれば修飾付き）とし、型引数は除去する（`extends Base<T>`は`extends Base`）。
- enum・recordは`extends`を出力しない。
- 多段のネストは、各型の`outer`をたどることで復元する。

#### 5.3.8 特殊行の共通の組み立て

- 座標は`[process1, マーカー, ページ, 0, 0, 0, 0, 0, 0]`とする。
- 要素が21件以上ある場合は、20件ごとに行を分け、`process3`をページ番号（0始まり）とする。
- enum行と型情報行は、要素が0件でも1行（arg列はすべて`-`）を出力する。定数行は0件なら出力しない。
- `role`は`記載なし`、`returnType`・`methodType`・`accessModifier`は`-`とする。

### 5.4 `StructureExtractor.java`

**目的：** メソッド・コンストラクタ本体から制御構造を抽出し、`process2`～`process9`の座標を組み立てる。

| 対応構造 | `processContent`形式 |
|---|---|
| if | `if (条件)` |
| else if | `else if (条件)` |
| else | `else` |
| for | `for (初期化; 条件; 更新)` |
| 拡張for | `for (変数 : iterable)` |
| while | `while (条件)` |
| do-while | `do {} while (条件)` |
| switch文 | `case 値:`（複数ラベルは`, `で連結）または`default:`。従来型・アロー型を区別しない |
| try | `try` |
| catch | `catch (例外引数)`。catch節ごとに個別の処理単位とする |
| finally | `finally` |

- if・else if・elseのチェーンは、同じ深さの処理単位の並びに展開する。
- 裸のブロック、ラベル付き文、synchronizedブロックは処理単位にせず、その内部を同じ深さとして展開する。
- 制御構造が入るのは`process2`～`process9`で、ネストは最大8段とする。それより深い制御構造は出力しない。
- 座標は、その深さの兄弟の中の番号（1始まり）を入れ、それより深い列は`0`とする。
- 次は抽出の対象外とする：三項演算子、`&&`・`||`の短絡評価、switch式、ラムダ式の本体、匿名クラス・ローカルクラスの内部。
- 条件式・初期化式・更新式・拡張forの変数とiterable・caseのラベル・catchの引数は、`AstText`でコメントを除いたテキストにする。

### 5.5 `AstText.java`

**目的：** ASTノードのテキスト化を一本化し、CSVの1セルにコメントが混入することを防ぐ。

**処理仕様：**

1. 元のASTを破壊しないよう、ノードを`clone()`する。
2. 複製から、次の3種類のコメントを除去する。
   - 自身に紐づくコメント（行コメント・ブロックコメント・Javadoc）
   - 子孫に紐づくコメント
   - どのノードにも属さないコメント（孤立コメント）
3. 複製の`toString()`を返す。`printTrimmed`は前後の空白を除く。

**適用箇所：**

| 対象 | 出力先 |
|---|---|
| import宣言 | `importList`（区切り文字` / `がコメント内に現れることを防ぐ） |
| 条件式・初期化式・更新式・拡張forの変数とiterable・caseのラベル・catchの引数 | 構造行の`processContent` |
| 引数の宣言 | 引数行のarg列 |
| アノテーション | `rawAnnotations` |
| 定数の初期化式 | 定数行のarg列 |
| 型パラメータ、`extends`・`implements`の型名 | 型情報行のarg列 |

`role`（Javadoc）は対象外とし、Javadocの全文を出力する。

### 5.6 `CsvOutput.java`

**目的：** 行モデルをCSVへシリアライズする。

**処理仕様：**

1. `outputDir`がなければ作成する。
2. 文字コードはBOM無しUTF-8固定とする。
3. 値にカンマ、ダブルクォート、改行（`\n`・`\r`）が含まれる場合はRFC 4180形式で引用する。
4. ダブルクォートは二重化する。
5. `validationMin`・`validationMax`は10進数の整数表記（long）で出力する。boolean値は`1`/`0`で出力する。
6. 出力後、ファイル名と行数（見出し行を含む）を標準出力へ表示する。

---

## 6. CSV入出力仕様

本章は、3種類のCSVの列定義の正とする。CSVをまたぐ事柄（ファイルの一覧と1行の単位、文字・CSVの形式、共通のセンチネルと状態の値、CSV間の関係と対応キー、`convModel`の値）は`別冊1_CSV定義.md`で扱う。

### 6.1 `ast_source_file_level.csv`

```text
appName,fileName,directoryPath,className,importList,lineCount,methodCount,variableCount,constantCount
```

**行の生成規則：**

- 1ファイルにつき、クラス外(-)行を必ず1行生成する。
- その後ろに、型ごとのクラス行を生成する（クラス・interface → enum → recordの順。ネストした型・ローカルの型も1行ずつ）。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| appName | 対象のアプリケーション名 | Configの`targetAppName` | ― | Config |
| fileName | ファイル名 | 拡張子付き | ― | ― |
| directoryPath | ファイルのあるディレクトリ | `targetAppDir`からの相対で`./…`、`/`区切り | 相対にできなければ絶対パス | method・fieldの`filePath`のディレクトリ部分 |
| className | 型の単純名 | ― | クラス外(-)行は`-` | method・fieldの`className` |
| importList | import宣言の全文（`import …;`、コメント除去）を` / `で連結 | static importも含む | クラス行は`-`。importが無いクラス外(-)行も`-` | ― |
| lineCount | CompilationUnitの終わりの位置の行番号 | 整数 | クラス行は`-1`。取得できなければ`0` | ― |
| methodCount | 宣言されたメソッドとコンストラクタの数 | recordは、合成行を作る場合に1を加算する | クラス外(-)行は`0` | ― |
| variableCount | `final`が書かれていないフィールドの変数の数 | 1つの宣言に複数の変数がある場合は個別に数える。修飾子の記述どおりに数える（interfaceのフィールドも記述どおり） | クラス外(-)行は`0` | field_levelの`field`行（constantCountとの合計） |
| constantCount | `final`が書かれたフィールドの変数の数 | enumは列挙子の数、recordは構成要素の数を加算する | クラス外(-)行は`0` | variableCountとの合計が、その型の`field`行の数と一致する（enumは列挙子の数だけ多い） |

### 6.2 `ast_method_level.csv`

```text
filePath,className,methodName,process1,...,process9,processContent,role,returnType,methodType,accessModifier,arg1,...,arg20
```

**行の種類：**

| 行 | process1 | process2 | process3 | processContent |
|---|---|---|---|---|
| 構造行 | メソッドの番号 | 1以上 | 座標 | 制御構造のテキスト |
| 引数行 | メソッドの番号 | `0` | `0` | `引数` |
| 空ファイル行 | `0` | `0` | `0` | 空文字 |
| enum行 | 代表値 | `-1` | ページ | `enum` |
| 定数行 | 代表値 | `-2` | ページ | `const` |
| 型情報行 | 代表値 | `-3` | ページ | `type` |

**行の並び：**

- 1つのメソッド・コンストラクタの中では、構造行 → 引数行の順に並ぶ。
- 各メソッド・コンストラクタに引数行を必ず1行生成する（引数が無い場合もarg列がすべて`-`の行を生成する）。
- 型の最後に特殊行が付く（順は5.3.4）。
- 空ファイル行は、型宣言が1つも無いファイル（`package-info.java`など）にだけ生成する。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| filePath | ファイルのパス | `targetAppDir`からの相対で`./…`、`/`区切り | 相対にできなければ絶対パス | fieldの`filePath` |
| className | 型の単純名 | ― | 空ファイル行は拡張子付きのファイル名 | source・fieldの`className` |
| methodName | メソッド名 | コンストラクタは`Constructor{process1}`。特殊行は`Constructor{代表値}`（5.3.4） | 空ファイル行は`-` | fieldの`parameter`行の`methodName` |
| process1 | 型の中のメソッドの番号 | 1始まり。採番の順は5.3.4。特殊行は代表値 | 空ファイル行は`0` | ― |
| process2～process9 | 制御構造の位置 | 構造行：その深さの兄弟の中の番号（1始まり）、それより深い列は`0`。引数行：すべて`0`。特殊行：`process2`にマーカー、`process3`にページ（0始まり）、ほかは`0` | 空ファイル行はすべて`0` | ― |
| processContent | 行の中身 | 構造行：5.4の形式。ほかは行の種類の値 | 空ファイル行は空文字 | ― |
| role | Javadocの全文（`/** */`を含む） | 構造行と引数行は、同じメソッドの値 | Javadocが無いとき・合成行・特殊行・空ファイル行は`記載なし` | ― |
| returnType | 戻り値の型 | JavaParserの型の文字列（`void`を含む） | コンストラクタ・合成行・特殊行・空ファイル行は`-` | ― |
| methodType | メソッドの性質 | 書かれた修飾子に応じて`静的`・`抽象`・`synchronized`・`final`をこの順に`+`で連結。recordの宣言されたコンストラクタは`record`、合成行は`record+暗黙` | 該当なし・クラス/interface/enumのコンストラクタ・特殊行・空ファイル行は`-` | ― |
| accessModifier | 修飾子のキーワード | ソースの記述にある修飾子（`public`・`static`・`final`など）を空白区切りで連結。合成行はrecord宣言の修飾子 | 修飾子が無いとき・特殊行・空ファイル行は`-` | ― |
| arg1～arg20 | 行の種類ごとの要素 | 引数行：引数の宣言（アノテーション・`final`・型・`...`・名前。コメント除去）を宣言順に。enum行：列挙子名。定数行：`名前 = 初期化式`。型情報行：5.3.7の要素 | 空きは`-`。構造行・空ファイル行はすべて`-`。引数行は21件目以降を出力しない（特殊行はページ分割する） | 引数行の要素は、fieldの`parameter`行。`methodtypeparam`の番号は`process1` |

### 6.3 `ast_field_level.csv`

```text
filePath,className,methodName,fieldKind,fieldName,fieldType,isFinal,validationMin,validationMax,nullable,rawAnnotations,isStatic,accessModifier
```

**行の生成規則：**

- 型ごとに、`field`行（recordは構成要素 → 本体で宣言されたフィールドの順）を出力し、その後にメソッド・コンストラクタの順で`parameter`行を出力する。
- 1つのフィールド宣言に複数の変数がある場合は、変数ごとに1行とする。
- `parameter`行は、引数の数にかかわらずすべての引数を出力する（method_levelのarg列と異なり、21件目以降も出力する）。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| filePath | ファイルのパス | method_levelと同じ | ― | methodの`filePath` |
| className | 型の単純名 | ― | ― | source・methodの`className` |
| methodName | 引数の所属するメソッド | メソッド名、または`Constructor{process1}` | `field`行は空文字 | methodの`methodName` |
| fieldKind | 行の種類 | `field` / `parameter`。recordの構成要素は、`field`行と、コンパクトコンストラクタまたは合成行の`parameter`行の両方に出る | ― | ― |
| fieldName | 名前 | フィールド・引数・構成要素の名前 | ― | ― |
| fieldType | 型 | JavaParserの型の文字列。可変長引数は要素の型（`...`は付かない。`...`はmethod_levelのarg列に残る） | ― | ― |
| isFinal | finalかどうか | `1`/`0`。interfaceのフィールドとrecordの構成要素は`1`。`parameter`行は`final`が書かれていれば`1` | ― | ― |
| validationMin | 下限の境界値 | `@Min`の`value`、`@Size`の`min`のうち、アノテーションの並びで最初に当たったもの。long の10進数 | アノテーションが無い・定数参照・演算式などは`-1` | ― |
| validationMax | 上限の境界値 | `@Max`の`value`、`@Size`の`max`のうち、アノテーションの並びで最初に当たったもの。long の10進数 | 同上 | ― |
| nullable | nullを許すか | `0`：`@NotNull`・`@NotBlank`・`@NotEmpty`、`1`：`@Nullable`。アノテーションの並びで最初に当たったもの | `-1` | ― |
| rawAnnotations | アノテーションの全文（コメント除去）を空白区切りで連結 | ― | アノテーションが無ければ`-` | ― |
| isStatic | staticかどうか | `1`/`0`。interfaceのフィールドは`1` | recordの構成要素と`parameter`行は`0` | ― |
| accessModifier | 修飾子のキーワード | フィールドの修飾子をソースの記述どおり空白区切りで連結（例：`private static final`） | 修飾子が無いとき・`parameter`行・recordの構成要素は`-` | ― |

**境界値の数値化：**

| 項目 | 内容 |
|---|---|
| 記述形式 | 単一値の形式（`@Min(1)`）と名前付き形式（`@Min(value = 1)`）の両方を扱う。`@Size`は名前付き形式の`min`・`max`を扱う |
| アノテーション名 | 修飾付きの名前（`@jakarta.validation.constraints.Min`）も単純名で判定する |
| 数値化 | JavaParserの整数リテラル（int / long）として数値化し、`L`接尾辞、`_`区切り、16進数・8進数・2進数の表記を扱う。long に収まらない符号なしの表記は、そのビット列のlongの値とする |
| 符号 | 単項の`-`（重なった場合は反転）・`+`を扱う |
| 定数参照・演算式 | 解決しない。`-1`とする |

**暗黙の修飾子の扱い：**

interfaceのフィールドの暗黙のstatic finalを反映するのは、field_levelの`isStatic`・`isFinal`と、定数行の対象の判定だけとする。source_file_levelの`variableCount`・`constantCount`、method_levelの`methodType`・`accessModifier`、field_levelの`accessModifier`は、ソースの記述どおりとし、解釈は後段（Cleaner）が行う。

---

## 7. エラーハンドリング方針

| エラー種別 | 実装上の処理 | プロセス終了コード |
|---|---|---|
| Config読込失敗 | 標準エラーへ`Config読み込みエラー: <内容>`、標準出力へ`Error......`を出力してreturn | 明示指定なし |
| 対象ディレクトリ走査失敗 | `catch Error`を出力し`false`を返す | 明示指定なし |
| 個別Javaファイルのパース失敗（フェーズ1） | `Parse Error`を出力し、そのファイルをスキップ | 正常処理を継続 |
| 個別Javaファイルの行組立失敗（フェーズ2） | `Build Error`を出力し、そのファイルをスキップ | 正常処理を継続 |
| CSVディレクトリ作成・書込失敗 | `catch Error`を出力し`false`を返す | 明示指定なし |
| 相対パス算出失敗 | 警告を出し、絶対パスをCSVへ格納 | 正常処理を継続 |
| 全体成功 | 3CSV出力後`Success!!!!`を表示 | 明示指定なし |

現行`Main`は`System.exit`を使用しないため、成否に応じた終了コード制御は行わない。

---

## 8. ビルド・依存関係

| 種別 | 名称 | バージョン | 用途 |
|---|---|---:|---|
| JDK | Java | 17 | コンパイル・実行 |
| ライブラリ | JavaParser Core | 3.26.1 | Java AST解析 |
| ライブラリ | Jackson Databind | 2.17.1 | Config読込 |
| Maven Plugin | maven-compiler-plugin | 3.13.0 | Java 17コンパイル |
| Maven Plugin | maven-shade-plugin | 3.5.3 | 依存込み実行可能JAR生成 |

メインクラスは`com.ast_tool.Main`。成果物は通常JARに加え、classifier `with-dependencies`のfat JARを生成する。

---

## 9. 実行ログ例

```text
Foo.java
Bar.java
ast_source_file_level.csv: 5行
ast_method_level.csv: 18行
ast_field_level.csv: 12行
Success!!!!
```

ファイル名はフェーズ1でパースする前に表示する。CSVの行数は見出し行を含む。

個別ファイル失敗時は次の形式とする。

```text
Parse Error: /path/to/Broken.java -> <JavaParserのエラー内容>
Build Error: ./main/java/.../Broken.java -> <エラー内容>
```

---

## 10. 制約・対象外

| 項目 | 内容 |
|---|---|
| 対象ファイル | `.java`のみ |
| テストソース | 絶対パスのどこかに`test`という名前のディレクトリがあるファイルは除外 |
| 対象の型宣言 | クラス・interface・enum・recordのみ。アノテーション型の宣言（`@interface`）はどのCSVにも出力しない（それだけのファイルは空ファイル行になる） |
| enumの列挙子の本体 | 列挙子ごとの本体（`A { … }`）の中のメソッドは出力しない |
| 匿名クラス | 型として出力しない |
| 最大制御階層 | `process2`～`process9`（最大8段） |
| 引数の列 | method_levelのarg列は20列。21件目以降のメソッド引数は出力しない（field_levelの`parameter`行はすべて出力する） |
| 式レベル分岐 | 三項演算子、`&&`、`||`、switch式、ラムダ式の本体は対象外 |
| 型解決 | シンボルソルバーを使用せず、JavaParserの型の文字列を記録 |
| 定数参照の名前解決 | 行わない。解決に必要な事実（型情報行・定数行）を出力し、解決は後段（Cleaner）が行う |
| JSON出力 | 対象外。CSV 3種類のみ |
| Docker・DB接続 | 本ツールの責務外 |

---

## 11. 確認観点

1. クラス、interface、ネストした型、ローカルの型、enum、recordのクラス行が、5.3.3の順で出力されること。
2. クラス外(-)行が1ファイルに1行出力され、importListがコメントを含まずに` / `で連結されること。
3. コンストラクタ先行の`process1`採番（recordは宣言されたコンストラクタ → 合成行 → メソッド）。
4. `process2`～`process9`の座標と、8段を超える制御構造が出力されないこと。
5. synchronizedブロック・裸のブロック・ラベル付き文の内部が、外側と同じ深さで出力されること。
6. 条件式・caseのラベル・catchの引数・引数の宣言・アノテーション・定数の初期化式にコメントが含まれないこと。
7. enum列挙子20件境界と複数ページ、列挙子0件でもenum行が1行出力されること。
8. 複数変数フィールド宣言の個別行化と、`variableCount`＋`constantCount`とfield行の数の対応。
9. `@Min`・`@Max`・`@Size`の単一値の形式と名前付き形式の両方で、境界値が抽出されること。
10. `100L`、`1_000`、`0xFF`、`-5`が、それぞれ10進数の整数として出力され、intの範囲を超えるlongの値が正しく出力されること。
11. 定数参照・演算式が`-1`になること。
12. nullabilityアノテーションの判定。
13. recordのクラス行の`methodCount`・`constantCount`が5.3.4・6.1のとおりであること。
14. recordの構成要素のアノテーションが`validationMin`・`validationMax`・`nullable`に反映されること。
15. 正準コンストラクタが無い場合にのみ合成行が1行出力され、構成要素が宣言順にarg列へ入り、`methodType`が`record+暗黙`であること。
16. 正準コンストラクタ、またはコンパクトコンストラクタが宣言されている場合は、合成行が出力されず、`methodType`が`record`であること。
17. コンパクトコンストラクタ本体の制御構造が、構造行として出力されること。
18. recordのみのファイルで、空ファイル行が出力されないこと。
19. 識別子名の収集で、修飾なし、単項マイナス付き、修飾付きの参照から、それぞれ名前が得られること。
20. 定数行が、static final（interfaceは暗黙）かつ整数リテラルで初期化され、名前が収集結果に含まれるフィールドのみ出力されること。
21. 型情報行が全型について出力され、要素が5.3.7の書式と順序どおりであり、型引数が除去されていること。
22. 21件以上の要素で、`process3`によるページ分割が行われること。
23. `process2`の`-1`・`-2`・`-3`の行が、構造行・引数行と衝突しないこと。
24. 特殊行が5.3.4の順序で出力されること。
25. interfaceのフィールドの`isStatic`・`isFinal`が`1`になること。
26. 可変長引数の`fieldType`が要素の型になり、method_levelのarg列に`...`が残ること。
27. カンマ、引用符、改行を含むCSV値。
28. 一部ファイルのパース失敗・行組立失敗後も残りを出力すること。
29. 実行ディレクトリに依存せず、トップConfig基準でパス解決されること。
