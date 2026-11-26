# ツール詳細設計書

- システム名：AST-TOOLS
- ツール名：java_ast_cleaner
- 作成日：2026-08-13
- 更新日：2026-11-06（実装に合わせて全面改訂。旧7CSVから5CSVへの作り直しを反映）
- 対応言語：Java 17
- 配置場所：Java/java_ast_cleaner/
- Maven座標：com.ast_tool:java-ast-cleaner:1.0.0

---

## 1. 概要

### 1.1 目的

`java_ast`が出力した3種類のAST CSVを読み込み、SQLiteが比較と結合だけで扱えるよう、トリミング・展開・名前の解決を行った5種類のCSVへ変換する。

- 1セルに複数の値を持つ列（import一覧、arg列、修飾子、caseのラベル、マルチキャッチの型、アノテーション）を、1要素1行または語彙ごとの列に展開する。
- 言語固有のアノテーションを、`annotation_config.json`によって言語非依存のスロット（境界値・null可否など）へ対応づける。
- 型の式を木に展開し、`lang_data_models.csv`によって言語共通の型（`convModel`）へ変換する。
- ASTツールが出力した事実（型情報行・定数行・import）から型の索引を組み立て、型名の特定と定数参照の解決を行う。確定できない場合は推測せず「未解決」とする。

SQLiteは、本ツールが出力する5種類のCSVだけを取り込む。旧版の7CSV（`importlist_data`・`enum_data`・`args_data`・`field_data`・`dto_data`・`return_data`・`object_data`）は廃止した。

### 1.2 処理の全体像

```text
トップConfigを読み込む
    ↓
入力を読み込む
    ├─ AST CSV 3種類（outputDir）
    ├─ lang_data_models.csv（型 → convModel）
    └─ annotation_config.json（アノテーション → スロット）
    ↓
ClassIdentity：同じファイルの同名の型だけ className を「外側.内側」に修飾（メモリ上のみ）
    ↓
TypeIndex：import・型情報行・定数行から型の索引を組み立てる
    ↓
5種類のCSVを出力（この順）
    ├─ source_file_level_cleaner.csv
    ├─ method_level_cleaner.csv
    ├─ field_level_cleaner.csv   （フィールド・引数の型の木を登録）
    │    └─ 戻り値の型の木を登録
    ├─ type_level_cleaner.csv
    └─ object_level_cleaner.csv
```

### 1.3 実行タイミング

`java_ast`が正常にCSVを生成した後、SQLiteへのデータ取込前に実行する。

```text
java_ast
    ↓ AST CSV 3種類
java_ast_cleaner
    ↓ Cleaner CSV 5種類
SQLite取込
```

### 1.4 ビルド・実行方法

```bash
cd Java/java_ast_cleaner
mvn clean package
java -jar target/java-ast-cleaner-1.0.0-with-dependencies.jar ../config.json
```

`Main`は第1引数をConfigパスとして使用し、引数省略時は`../config.json`を参照する。`Java/java_ast_cleaner`で実行すると、トップConfig（`Java/config.json`）を読み込む。

---

## 2. ディレクトリ構成

```text
Java/
├── config.json                              ← Java配下3ツールの共通設定
├── results/                                 ← AST入力・Cleaner出力の共通領域
└── java_ast_cleaner/
    ├── pom.xml
    ├── exec.md                              ← 実行方法・入出力のメモ
    ├── annotation_config.json               ← アノテーション → スロットの対応表
    └── src/main/java/com/ast_tool/cleaner/
        ├── Main.java                        ← エントリポイント
        ├── CleanerConfig.java               ← Config読込・パス解決
        ├── JavaAstCleaner.java              ← 全体の処理順の制御・戻り値の型の登録
        ├── CsvUtil.java                     ← CSV読込・書込
        ├── RowKind.java                     ← method_levelの行の種類の判定
        ├── LangModels.java                  ← lang_data_models の読込
        ├── AnnotationConfig.java            ← annotation_config.json の読込・照合
        ├── AnnotationParser.java            ← rawAnnotations の構文解析・属性値のトリミング
        ├── Literals.java                    ← リテラルの数値化・定数式の畳み込み
        ├── ImportInfo.java                  ← import宣言1件の分解
        ├── ClassIdentity.java               ← 同名の型の className の修飾
        ├── TypeIndex.java                   ← 型の索引・型名の特定・定数参照の解決
        ├── SourceFileCleaner.java           ← source_file_level_cleaner.csv
        ├── MethodLevelCleaner.java          ← method_level_cleaner.csv
        ├── FieldLevelCleaner.java           ← field_level_cleaner.csv
        ├── TypeLevelCleaner.java            ← type_level_cleaner.csv
        └── ObjectLevelCleaner.java          ← object_level_cleaner.csv
```

`target/`および`dependency-reduced-pom.xml`はMaven生成物であり、設計対象のソース構成には含めない。

---

## 3. 設定仕様

### 3.1 使用設定

| 設定名 | 型 | 必須 | 説明 |
|---|---|---:|---|
| `outputDir` | string | ○ | AST入力とCleaner出力が共用するディレクトリ |
| `sourceFileCsv` | string | ○ | ソースファイルレベルCSV（`outputDir`基準） |
| `methodCsv` | string | ○ | メソッドレベルCSV（`outputDir`基準） |
| `fieldCsv` | string | ○ | フィールドレベルCSV（`outputDir`基準） |
| `langDataModelsCsv` | string | ○ | 型と`convModel`の対応を持つCSV |
| `annotationConfigJson` | string | － | アノテーション → スロットの対応表。未指定時`./annotation_config.json` |
| `language` | string | － | `lang_data_models.csv`から抽出する言語。既定値`java` |

### 3.2 パス解決

| 項目 | 基準 |
|---|---|
| `outputDir`・`langDataModelsCsv`・`annotationConfigJson` | Config配置ディレクトリ |
| `sourceFileCsv`・`methodCsv`・`fieldCsv` | 解決済みの`outputDir` |

- 絶対パスが指定された項目は正規化のみを行う。
- Cleanerが使用しない共通Config項目は無視する。

### 3.3 共通Config例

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

### 3.4 `annotation_config.json`

言語固有のアノテーションを、言語非依存の意味へ対応づける表。`lang_data_models.csv`が型を対応づけるのと同じ役割で、言語ごとに用意する。

| 区分 | 項目 | 内容 |
|---|---|---|
| `slots` | `annotation`・`fqn`・`attribute`・`slot`・`fixedValue`・`inclusive` | アノテーションの属性を、スロット（`VALUE_MIN`・`VALUE_MAX`・`LENGTH_MIN`・`LENGTH_MAX`・`SIZE_MIN`・`SIZE_MAX`・`DIGITS_INTEGER`・`DIGITS_FRACTION`）へ対応づける。`attribute`が無い定義は、アノテーションがあるだけで`fixedValue`・`inclusive`を入れる（`@Positive`など） |
| `nullRules` | `annotation`・`fqn`・`rule` | null可否の規則（`null禁止`・`空禁止`・`空白禁止`・`null可`） |
| `inclusiveAttributes` | `annotation`・`fqn`・`attribute` | 境界を含むかを表す属性（`@DecimalMin`の`inclusive`など） |
| `bindingAttributes` | `annotation`・`fqn`・`attribute`・`column` | 引数の結び付けの属性を、`BIND_REQUIRED`・`BIND_DEFAULT_VALUE`の列へ対応づける |
| `knownConstants` | 名前 → 値 | 解析対象外だが値が固定の定数（`Integer.MAX_VALUE`など） |

- 照合は、`fqn`を書いた定義は完全修飾名の一致だけで、書いていない定義は単純名の一致で行う。
- アノテーションの完全修飾名は、修飾付きで書かれていればその名前、そうでなければ同じファイルの単一の型importのうち単純名が一致するものの名前とする。どちらでもなければ完全修飾名は無いものとする。
- ファイルが存在しない場合は、標準エラーへ警告を出し、空の対応表で処理を続ける（スロット化を行わない）。

---

## 4. クラス・データ定義

### 4.1 `CleanerConfig`

| フィールド | 型 | 説明 |
|---|---|---|
| `sourceFileCsv` | String | 解決済みソースファイルレベルCSVパス |
| `methodCsv` | String | 解決済みメソッドレベルCSVパス |
| `fieldCsv` | String | 解決済みフィールドレベルCSVパス |
| `langDataModelsCsv` | String | 解決済み言語データモデルCSVパス |
| `annotationConfigJson` | String | 解決済みアノテーション対応表のパス |
| `language` | String | 型対応表の言語絞込み値 |
| `outputDir` | String | 解決済み共通出力ディレクトリ |

### 4.2 `LangModels`

`lang_data_models.csv`のうち、`language`列がConfigの`language`と大文字小文字を無視して一致する行の`data_model` → `conv_model`を保持する。`data_model`・`conv_model`のどちらかが空の行は登録しない。

### 4.3 解決の状態（`TypeIndex`の定数）

| 値 | 意味 |
|---|---|
| `-` | 該当なし |
| `確定` | 値が確定した |
| `未解決` | 値を確定できなかった（推測で補わない） |
| `対象外` | `groups`付きのアノテーションのため、境界値として扱わない |

### 4.4 `TypeIndex.TypeInfo`

| フィールド | 説明 |
|---|---|
| `filePath`・`typeName` | 型の位置と名前（`typeName`はClassIdentityの修飾後） |
| `packageName` | 型情報行の`package`。無ければ`-` |
| `outerTypeName` | 型情報行の`outer`。無ければ`-` |
| `fqn` | パッケージ＋外側の型の連鎖（単純名）＋型の単純名 |
| `typeKind` | 型の種別（5.7.2） |
| `extendsNames`・`implementsNames` | 型情報行の`extends`・`implements`に書かれた名前 |
| `constants` | 定数行の定数名 → 初期化式のテキスト |
| `declaredKind` | 型情報行の`kind` |
| `typeParams` | 型情報行の`typeparam`の名前（上限の記述を除いた先頭の語） |
| `methodTypeParams` | 型情報行の`methodtypeparam`の`process1` → 名前の集合 |

### 4.5 `RowKind`

ASTのmethod_levelの行の種類を、`processContent`で判定する。

| 値（ラベル） | 判定 |
|---|---|
| `ARGUMENT`（`argument`） | `processContent`が`引数` |
| `ENUM`（`enum`） | `enum` |
| `CONST`（`const`） | `const` |
| `TYPE`（`type`） | `type` |
| `EMPTY_FILE`（`emptyFile`） | 空文字 |
| `STRUCTURE`（`structure`） | 上記以外 |

arg列を展開する行は、`ARGUMENT`・`ENUM`・`CONST`・`TYPE`とする。

---

## 5. 各ファイルの処理仕様

### 5.1 `Main.java`

1. 第1引数、または既定値`../config.json`をConfigパスとする。
2. `CleanerConfig.load`を実行する。
3. `JavaAstCleaner.execute`を実行し、結果に応じて`Success!!!!`または`Error......`を標準出力へ表示する。
4. 例外時は、標準エラーへ`Java AST Cleanerエラー: <内容>`とスタックトレースを出力し、標準出力へ`Error......`を表示する。

### 5.2 `CleanerConfig.java`

1. Configパスを絶対パス化・正規化し、JacksonでJSONをデシリアライズする（使用しない項目は無視）。
2. `outputDir`をConfig配置ディレクトリ基準で解決する。
3. 3つの入力CSVを`outputDir`基準で解決する。
4. `langDataModelsCsv`をConfig配置ディレクトリ基準で解決する。
5. `annotationConfigJson`が未指定なら`./annotation_config.json`とし、Config配置ディレクトリ基準で解決する。

### 5.3 `CsvUtil.java`

**読込仕様：**

- UTF-8で全体を読み込む。先頭にBOMがあれば除く。
- カンマ、CRLF/LF、引用符、引用セル内改行、二重化引用符を解析する。
- 先頭行をヘッダーとして、各データ行を列名 → 値の対応へ変換する。列不足は空文字として補う。
- 1セルだけの空行は読み飛ばす。
- 値の取得で、空文字・nullは呼び出し側の既定値に置き換える。整数として読めない値も既定値とする。

**書込仕様：**

- 親ディレクトリを作成し、BOM無しUTF-8で常に上書きする。
- カンマ、引用符、CR/LFを含むセルを引用し、引用符を二重化する。
- 行の区切りはOSの改行（`BufferedWriter.newLine`）とする。
- 出力後、ファイル名と行数（見出し行を含む）を標準出力へ表示する。

### 5.4 `JavaAstCleaner.java`

1. AST CSV 3種類を読み込む。
2. `LangModels`・`AnnotationConfig`を読み込む。
3. `ClassIdentity.qualify`で、同名の型のclassNameを修飾する（読み込んだ行をメモリ上で書き換える。ASTのCSVは変更しない）。
4. `TypeIndex.build`で型の索引を組み立てる。
5. `SourceFileCleaner`・`MethodLevelCleaner`の順に出力する。
6. `FieldLevelCleaner`で出力する。このとき、フィールドと引数の型の木を`ObjectLevelCleaner`へ登録する。
7. 戻り値の型の木を登録する。対象は引数行のうち`returnType`が`-`でないもの（コンストラクタ・合成行・特殊行は対象外）とし、持ち主は`ownerKind=return`・`ownerName=return`・`argIndex=-1`とする。
8. `TypeLevelCleaner`・`ObjectLevelCleaner`の順に出力する。
9. 例外を送出しなければ`true`を返す。

### 5.5 `ClassIdentity.java`

**目的：** 同じファイルに同名の型が複数ある場合に限り、classNameを「外側.内側」の形に書き換え、キー（`filePath`・`className`・`process1`…）の衝突を防ぐ。名前が衝突していない型のclassNameは変えない。

**区別の根拠（ASTの出力順）：**

- method_level：ASTは1つの型の行を続けて書き、型情報行が型の行群の最後になる（20件ごとにページ分割され、`process3`が0, 1, …と続く）。
- source_file_level：クラス外(-)行の後に、クラス行がmethod_levelと同じ順（クラス・interface → enum → record）で並ぶ。
- field_level：`fieldKind=field`の行の数が、クラス行の`variableCount + constantCount`に一致するものとして、型ごとに割り当てる。

**処理フロー：**

1. method_levelの行をファイルごとに分け（空ファイル行とclassNameが`-`の行は除く）、型のブロックに切り分ける。classNameが変わった時点、または型情報行の後に、型情報行のページの続きでない行が来た時点で、次のブロックとする。型情報行の`outer`をブロックの外側の型の名前とする。
2. 同じファイルに同名のブロックが無ければ、そのファイルは書き換えない。
3. source_fileのクラス行とfield_levelの`field`行を、ブロックへ割り当てる。クラス行の数・並び、field行の数が一致しなければ、そのファイルは書き換えず、標準エラーへ`[ClassIdentity] 同名クラスを修飾しません: <ファイル>（<理由>）`を出力する。
4. 修飾名を決める。名前が一意なブロックはその名前、同名のブロックは「外側のブロックの修飾名.名前」とする。外側のブロックは、直前にある最も近い同名のものとし、直前に無ければ直後の最も近いものとする（enum・recordの中の型は外側が後ろに書かれるため）。修飾しても重複する場合は、2つ目以降に`$2`・`$3`を付ける。
5. method_levelの行・source_fileのクラス行・field_levelの`field`行のclassNameを修飾名に書き換え、型情報行の`outer`も外側の修飾名に書き換える。
6. 書き換えたファイルがあれば、標準エラーへ`[ClassIdentity] 同名クラスを修飾したファイル数: <件数>`を出力する。

### 5.6 `ImportInfo.java`

import宣言1件（`import [static ]名前[.*];`の形）を、文字列の規則で分解する。

| 項目 | 値 |
|---|---|
| `name` | `import`・`static`・`;`・`.*`を除いた名前 |
| `isStatic`・`isWildcard` | `static`があるか、`.*`で終わるか |
| `typeName` | 単一の型import：最後の名前／単一のstatic import：最後から2番目の名前／staticのワイルドカード：最後の名前／型のワイルドカード：`-` |
| `memberName` | 単一のstatic importの最後の名前。それ以外は`-` |

### 5.7 `TypeIndex.java`

#### 5.7.1 構築

1. source_fileのクラス外(-)行の`importList`を` / `で分割し、ファイルごとのimportの一覧を作る。
2. method_levelの型情報行・定数行から、`filePath`＋`className`ごとに`TypeInfo`を作る。型情報行のスロットは、先頭の語（`package`・`outer`・`kind`・`typeparam`・`methodtypeparam`・`extends`・`implements`）で振り分け、定数行のスロットは`=`の左右で定数名と初期化式に分ける。
3. 型の種別を決める（5.7.2）。
4. 完全修飾名を組み立てる。外側の型は`outer`を同じファイルの中でたどり、連鎖には単純名を使う。パッケージが`-`なら連鎖だけとする。
5. 単純名の索引を作る。

#### 5.7.2 型の種別

型情報行の`kind`があればそれを使う。無い場合（`kind`を出力しない古いASTの出力）は、次の順で導き、根拠が揃わなければ`UNKNOWN`とする（推測で`CLASS`としない）。

| 順 | 種別 | 根拠 |
|---|---|---|
| 1 | `ENUM` | enum行がある |
| 2 | `RECORD` | `methodType`に`record`を含む引数行がある |
| 3 | `INTERFACE` | `methodType`に`抽象`があり`accessModifier`に`abstract`が無い引数行、または`accessModifier`に`default`がある引数行がある |
| 4 | `CLASS` | コンストラクタの引数行、または`抽象`・`default`・`static`・`静的`のいずれも無い引数行がある |

#### 5.7.3 型名の特定

書かれた名前が、解析対象内のどの型を指すかを、次の順で特定する。

1. 完全修飾名の一致。
2. 修飾付きの名前は、修飾部分の型を特定したうえで、その直接のメンバー型。修飾なしの名前は、字句上の入れ子（自身 → 外側 → さらに外側）の直接のメンバー型、または自身・外側の型そのもの。
3. 同じファイル内の同名の型。
4. 単一の型importの名前の完全修飾名の一致。
5. 同じパッケージで単純名が一意の型。
6. 解析対象全体で単純名が一意の型。

修飾付きの型（`Map.Entry`など）を型の木で扱うときは、完全修飾名の一致、または外側の型を特定したうえでの入れ子の型だけを使い、単純名だけで別の型に当てはめない。

#### 5.7.4 型変数の判定

名前が型変数かどうかを、そのメソッド（`process1`）の型パラメータ → 型自身の型パラメータ → 外側の型の型パラメータ、の順に探して判定する。ASTが出力した型パラメータの宣言だけを使い、名前の形から推測しない。

#### 5.7.5 定数参照の解決

| 順 | 探索先 |
|---|---|
| 0 | `knownConstants` |
| 1 | 修飾付きの名前（`X.N`）は、`X`を5.7.3で特定し、その型と上位の型 |
| 2 | 修飾なしの名前は、自身の型と上位の型 |
| 3 | 外側の型の連鎖（それぞれの上位の型を含む） |
| 4 | static import（単一は`memberName`が一致するもの、ワイルドカードはすべて）。型は5.7.3で特定し、できなければ`typeName`の単純名が一意の型 |

- 上位の型は、`extends`・`implements`を5.7.3で特定しながら、近い順（同じ距離ごと）に探す。同じ距離の複数の型で見つかった場合は曖昧として`未解決`とする。解析対象外の型に当たった経路は打ち切る。
- 見つかった初期化式は整数リテラルとして数値化し、できなければ`未解決`とする。
- どこにも無ければ`未解決`とする。

### 5.8 `AnnotationParser.java`

- `rawAnnotations`を空白で分割せず、ダミーのフィールド宣言に付けて構文解析する（文字列リテラルに空白・カンマ・`@`が入り得るため）。解析に失敗した場合は`PARSE_ERROR`とする。
- アノテーションごとに、書かれた名前・単純名・属性（単一値形式は`value`）を持つ。
- 属性値のトリミング：文字列・文字は引用符を除く、booleanは`true`/`false`、整数は10進数、小数は正規化、クラスリテラルは`.class`を除く、配列は`{A, B}`、それ以外は式のテキスト。

### 5.9 `Literals.java`

| 処理 | 内容 |
|---|---|
| 整数リテラルの数値化 | `_`区切り、先頭の`-`・`+`（重なった場合は反転）、`L`接尾辞、16進数・8進数・2進数を扱う。long に収まらない符号なしの表記は、そのビット列のlongの値 |
| 小数の正規化 | `d`・`D`・`f`・`F`接尾辞と`_`を除き、BigDecimalで10進数の文字列にする（小数部の末尾の0は除く） |
| 定数式の畳み込み | 括弧、整数リテラル、整数として読める文字列リテラル、名前の参照（解決関数に委ねる）、単項の`-`・`+`、`+`・`-`・`*`・`/`・`%`を畳み込む。修飾付きの参照は、全体の名前 → 最後の識別子の順に解決する。0除算・確定できない要素があれば確定しない |

### 5.10 `SourceFileCleaner.java`

- ASTのsource_fileの行（ClassIdentityの修飾後）を順に処理する。
- クラス外(-)行は、`importList`を` / `で分割し、import 1件につき1行にする。importが無ければ1行とする。
- クラス行は1行とし、importの列は埋め草とする。
- 件数の列（`lineCount`・`methodCount`・`variableCount`・`constantCount`）はそのまま引き継ぐ。

### 5.11 `MethodLevelCleaner.java`

ASTのmethod_levelの行（ClassIdentityの修飾後）1件につき、次の行をこの順で出力する。キー列（`filePath`・`className`・`methodName`・`process1`～`process9`・`processContent`）は変更しない。深さ・親子関係・兄弟の順序・制御構造のまとまりは、SQL側で`processN`列を使って処理する。

| rowType | 出力する条件 | 内容 |
|---|---|---|
| `BASE` | 常に1行 | 構造行は制御構造の種類と中身を列に分ける。すべての行に修飾子の語彙ごとの列を付ける |
| `ITEM` | 構造行がcase・catchのとき | caseのラベル（括弧・引用符の内側を除いたトップレベルのカンマで分割）、catchの型（構文解析し、マルチキャッチは型ごと）を1件1行にする |
| `SLOT` | 引数行・enum行・定数行・型情報行 | arg列のうち`-`でない値を1件1行にする |

**制御構造の分解：** `processContent`を、`else`・`try`・`finally`・`default:`・`case `・`catch (`・`do {} while (`・`while (`・`else if (`・`if (`・`for (`の順に判定する。`for`は構文解析して、古典的forと拡張forに分ける（解析に失敗した場合は`for`とし、括弧の中をそのまま残す）。どれにも当たらなければ`unknown`とする。

**SLOTの解析：**

- 引数行：arg列を`Parameter`として構文解析し、名前・型の文字列・final・可変長・アノテーションを取り出す。解析に失敗した場合は、名前・型・アノテーションを`-`とし、`constValueState`に`PARSE_ERROR`を入れる。
- 定数行：`=`の左を定数名、右を整数リテラルとして数値化する。
- 型情報行：最初の空白の左をキーワード、右を名前とする。
- enum行：値を列挙子名とする。

### 5.12 `FieldLevelCleaner.java`

**行の作り方：**

1. ASTのfield_levelの`field`行（staticを含む）を1件1行で出力する。
2. ASTのmethod_levelの引数行のarg1～arg20を、1件1行で出力する。arg列を`Parameter`として構文解析し、名前・型・final・可変長・アノテーションを取り出す。引数は`process1`と`argIndex`（arg列の番号）を持つため、オーバーロードでも取り違えない。ASTのfield_levelの`parameter`行は使わない。

**型の木の登録：** staticでないフィールドと、解析できた引数の型を`ObjectLevelCleaner`へ登録し、`objectRootId`に根の番号を入れる。staticフィールドはテスト対象の入力にも依存先にもならないため登録しない。

**アノテーションのスロット化：** アノテーションごとに、`annotation_config.json`の定義（3.4）を照合して値を作る。ASTの`validationMin`・`validationMax`・`nullable`は使わず、ここで置き換える。境界値を`lang_data_models`の値で代替しない。

| 対象 | 規則 |
|---|---|
| `groups` | 属性`groups`があるアノテーションは、スロットの状態を`対象外`とし、null可否の判定にも使わない。`HAS_GROUPS`を`1`、`GROUPS_VALUE`に最後に見つかった値を入れる |
| null可否 | `空白禁止` ＞ `空禁止` ＞ `null禁止` ＞ `null可`の最も強いものを採る |
| 結び付けの属性 | `bindingAttributes`の属性があれば、トリミングした値を入れる |
| 境界を含むか | `inclusiveAttributes`の属性があれば、`true`なら`1`、それ以外は`0`。`fixedValue`の定義に`inclusive`があればそれを使う |
| 値（属性なし） | `fixedValue`を整数として数値化する |
| 値（属性あり） | 属性が書かれていなければ作らない。文字列リテラルは整数、できなければ小数として扱う。小数のリテラルは小数として正規化する。それ以外は定数式として畳み込み、名前は`knownConstants` → `TypeIndex`の定数参照の解決（5.7.5）で数値にする。確定できなければ`未解決` |
| 同じスロットに複数 | 先に`確定`したものを残す。まだ`確定`していなければ、後のもので置き換える |

### 5.13 `TypeLevelCleaner.java`

`TypeIndex`の型ごとに出力する。継承関係が無い型は`refKind=-`の1行、ある型は`extends` → `implements`の順に1件1行とする。参照先が解析対象内であれば、`refFqn`に完全修飾名を入れる（SQL側で等号結合できる）。

### 5.14 `ObjectLevelCleaner.java`

**目的：** 型の式（`List<Map<String, Object>>`など）を木に展開し、木の参照・位置・型の状態をすべて列として持たせる。

**登録：** 持ち主（ファイル・型・メソッド・`process1`・種類・名前・引数の位置・可変長か）と型の文字列を受け取り、根の番号を返す。型の文字列が空・`-`なら登録せず`-1`を返す。構文解析に失敗した場合は`PARSE_ERROR`のノードを1件だけ作る。

**convModelとtypeStateの決め方（上から順に判定）：**

| 順 | 条件 | convModel | typeState | unresolvedReason |
|---|---|---|---|---|
| 1 | void | `VOID` | `RESOLVED` | `-` |
| 2 | ワイルドカード | `OBJECT` | `UNRESOLVED` | `WILDCARD` |
| 3 | 配列 | `lang_data_models`の`[]`（無ければ`COLLECTION`） | `RESOLVED` | `-` |
| 4 | 修飾も型引数も無く、型変数と判定された名前（5.7.4） | `OBJECT` | `UNRESOLVED` | `TYPE_VARIABLE` |
| 5 | 書かれた名前（修飾を含む）が`lang_data_models`にある | 対応する値 | `RESOLVED` | `-` |
| 6 | 修飾が無いかパッケージ（小文字で始まる）で、基底名が`lang_data_models`にある | 対応する値 | `RESOLVED` | `-` |
| 7 | 解析対象内の型として特定できた（5.7.3） | 種別が`ENUM`なら`ENUM`、それ以外は`OBJECT` | `PROJECT_TYPE` | `-` |
| 8 | 上記以外 | `OBJECT` | `UNRESOLVED` | `UNKNOWN_TYPE` |

型変数の判定は`lang_data_models`の型名より優先する（型変数は同名の型より優先して参照されるため）。

**子ノード：**

| 親 | 子 |
|---|---|
| 配列 | 要素の型を`ELEMENT`として1件 |
| 可変長引数の根 | 同じ型を`ELEMENT`として1件（根の`convModel`は宣言された要素の型で決まり、`isVarArgs=1`） |
| 境界のあるワイルドカード | 境界の型を`TYPE_ARG`として1件 |
| 型引数を持つ型 | 基底名の`convModel`が`MAP`なら第1・第2の型引数を`KEY`・`VALUE`、それ以外は`TYPE_ARG`とし、型引数の数だけ |

---

## 6. 入出力CSV仕様

本章は、Cleaner CSV 5種類の列定義の正とする。CSVをまたぐ事柄（ファイルの一覧と1行の単位、文字・CSVの形式、共通のセンチネルと状態の値、CSV間の関係と対応キー、`convModel`の値）は`別冊1_CSV定義.md`で扱う。

### 6.1 入力

| ファイル | 使う列・行 |
|---|---|
| `ast_source_file_level.csv` | 全行。クラス外(-)行の`importList`、クラス行の件数の列 |
| `ast_method_level.csv` | 全行。引数行のarg列は引数の唯一の入力とする |
| `ast_field_level.csv` | `field`行のみ（`validationMin`・`validationMax`・`nullable`は使わない） |
| `lang_data_models.csv` | `language`・`data_model`・`conv_model` |
| `annotation_config.json` | 3.4 |

### 6.2 `source_file_level_cleaner.csv`

```text
n,appName,fileName,directoryPath,filePath,className,lineCount,methodCount,variableCount,constantCount,importIndex,importRaw,importName,isStatic,isWildcard,importTypeName,importMemberName
```

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| n | 行番号 | 1始まりの連番 | ― | ― |
| appName・fileName・directoryPath | ASTの値 | ― | 空なら`-` | ― |
| filePath | ファイルのパス | `directoryPath`（末尾の`/`を除く）＋`/`＋`fileName` | ― | method・field・type・objectの`filePath` |
| className | 型の名前 | ASTの値。同名の型はClassIdentityの修飾名 | クラス外(-)行は`-` | 各CSVの`className`、typeの`typeName` |
| lineCount・methodCount・variableCount・constantCount | ASTの値をそのまま | ― | 空なら`-1`・`0`・`0`・`0` | ― |
| importIndex | ファイルの中のimportの番号 | 1始まり | importの行でなければ`-1` | ― |
| importRaw | import宣言の全文 | `import …;` | `-` | ― |
| importName | `import`・`static`・`;`・`.*`を除いた名前 | ― | `-` | ― |
| isStatic・isWildcard | static importか、`.*`か | `1`/`0` | `0` | ― |
| importTypeName | importの型の単純名 | 5.6の`typeName` | `-` | ― |
| importMemberName | 単一のstatic importのメンバー名 | 5.6の`memberName` | `-` | ― |

### 6.3 `method_level_cleaner.csv`

```text
n,rowType,rowKind,filePath,className,methodName,process1,...,process9,processContent,role,returnType,methodType,accessModifier,controlKind,controlText,controlText2,controlText3,catchTypeCount,mtStatic,mtAbstract,mtSynchronized,mtFinal,mtRecord,mtImplicit,amVisibility,amAbstract,amDefault,amNative,amStrictfp,unknownModifiers,itemKind,itemIndex,itemText,slotIndex,slotRaw,argName,argTypeRaw,argIsFinal,argIsVarArgs,argAnnotationsRaw,constName,constValue,constValueState,refKind,refName,enumConstName
```

ASTのmethod_levelの1行につき、`BASE`の行の直後に、その行の`ITEM`・`SLOT`の行が続く（5.11）。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| n | 行番号 | 1始まり | ― | ― |
| rowType | 行の形 | `BASE`・`ITEM`・`SLOT` | ― | ― |
| rowKind | ASTの行の種類 | 4.5のラベル | ― | ― |
| filePath・className・methodName | ASTの値。classNameは修飾後 | ― | 空なら`-` | field・objectの同名の列 |
| process1～process9 | ASTの値 | ― | 空なら`0` | ― |
| processContent | ASTの値をそのまま | ― | ― | ― |
| role・returnType・methodType・accessModifier | ASTの値をそのまま | ― | 空なら`-` | ― |
| controlKind | 制御構造の種類 | `if`・`else if`・`else`・`for`・`foreach`・`while`・`do`・`case`・`default`・`try`・`catch`・`finally`・`unknown`（構造行の`BASE`・`ITEM`） | `-` | ― |
| controlText | 制御構造の中身1 | `if`・`else if`・`while`・`do`：条件。`case`：ラベル全体。`catch`：括弧の中。`for`：初期化（`, `で連結）。`foreach`：変数。`unknown`：`processContent`の全文。forの解析に失敗したときは括弧の中の全体 | `-`（forの初期化が無いときも`-`） | ― |
| controlText2 | 制御構造の中身2 | `for`：条件。`foreach`：iterable | `-` | ― |
| controlText3 | 制御構造の中身3 | `for`：更新（`, `で連結） | `-` | ― |
| catchTypeCount | catchの型の数 | catchの`BASE`のみ | `-1` | ― |
| mtStatic・mtAbstract・mtSynchronized・mtFinal・mtRecord・mtImplicit | `methodType`を`+`で分けた語 | それぞれ`静的`・`抽象`・`synchronized`・`final`・`record`・`暗黙`（すべての行に付く） | `-` | ― |
| amVisibility | `accessModifier`の可視性 | `public`・`protected`・`private` | `-` | ― |
| amAbstract・amDefault・amNative・amStrictfp | `accessModifier`の語 | それぞれ`abstract`・`default`・`native`・`strictfp` | `-` | ― |
| unknownModifiers | 上のどれにも当たらない修飾子 | 空白で連結。`static`・`final`・`synchronized`は`methodType`と同じ事実のため入れない | `-` | ― |
| itemKind | `ITEM`の種類 | `caseLabel`・`catchType` | `-` | ― |
| itemIndex | `ITEM`の番号 | 1始まり | `-1` | ― |
| itemText | `ITEM`の中身 | caseのラベル、catchの型 | `-` | ― |
| slotIndex | `SLOT`の位置 | 引数行：arg列の番号。enum行・定数行・型情報行：ページ×20＋arg列の番号 | `-1` | fieldの`argIndex`、objectの`argIndex` |
| slotRaw | arg列の値 | ― | `-` | ― |
| argName・argTypeRaw | 引数の名前・型の文字列 | 引数行の`SLOT`。型は可変長の記号・アノテーション・finalを除いた型の式 | `-` | fieldの`parameter`行 |
| argIsFinal・argIsVarArgs | finalか、可変長か | `1`/`0` | `0` | ― |
| argAnnotationsRaw | 引数のアノテーション | 空白で連結 | `-` | ― |
| constName | 定数名 | 定数行の`SLOT`の`=`の左 | `-` | ― |
| constValue | 定数の値 | 整数（long） | `-1` | ― |
| constValueState | 定数の値の状態 | 定数行の`SLOT`：`確定`・`未解決`。引数行の`SLOT`の解析に失敗したとき：`PARSE_ERROR` | `-` | ― |
| refKind・refName | 型情報行の`SLOT`のキーワードと残り | `package`・`outer`・`kind`・`typeparam`・`methodtypeparam`・`extends`・`implements` | `-`（空白が無ければrefKindに全体、refNameは`-`） | ― |
| enumConstName | 列挙子名 | enum行の`SLOT` | `-` | ― |

### 6.4 `field_level_cleaner.csv`

```text
n,filePath,className,methodName,process1,argIndex,fieldKind,fieldName,fieldType,isFinal,isVarArgs,rawAnnotations,annotationState,VALUE_MIN_INT,VALUE_MIN_DEC,VALUE_MIN_STATE,VALUE_MIN_SOURCE,VALUE_MIN_INCLUSIVE,VALUE_MAX_INT,VALUE_MAX_DEC,VALUE_MAX_STATE,VALUE_MAX_SOURCE,VALUE_MAX_INCLUSIVE,LENGTH_MIN,LENGTH_MAX,LENGTH_STATE,LENGTH_SOURCE,SIZE_MIN,SIZE_MAX,SIZE_STATE,SIZE_SOURCE,DIGITS_INTEGER,DIGITS_FRACTION,DIGITS_STATE,DIGITS_SOURCE,NULL_RULE,NULL_RULE_SOURCE,HAS_GROUPS,GROUPS_VALUE,BIND_REQUIRED,BIND_DEFAULT_VALUE,objectRootId,isStatic,accessModifier
```

先に`field`行（ASTのfield_levelの順）、その後に`parameter`行（ASTのmethod_levelの引数行の順、arg列の順）を出力する。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| n | 行番号 | 1始まり | ― | ― |
| filePath・className | ファイル・型（修飾後） | ― | ― | method・objectの同名の列 |
| methodName・process1・argIndex | 引数の持ち主と位置 | `parameter`行のみ。`argIndex`はarg列の番号 | `field`行は`-`・`-1`・`-1` | methodの引数行の`SLOT`（`slotIndex`） |
| fieldKind | 行の種類 | `field`・`parameter` | ― | ― |
| fieldName | 名前 | ― | 引数の解析に失敗したら`-` | ― |
| fieldType | 型 | `field`：ASTの`fieldType`。`parameter`：解析した型の文字列（可変長引数は要素の型） | 引数の解析に失敗したらarg列の値の全文 | ― |
| isFinal | finalか | `field`：ASTの値。`parameter`：解析した値 | ― | ― |
| isVarArgs | 可変長か | `1`/`0` | `field`行は`0` | ― |
| rawAnnotations | アノテーションの全文 | `field`：ASTの値。`parameter`：解析したアノテーションを空白で連結 | `-` | ― |
| annotationState | アノテーション（引数は引数全体）の解析結果 | `確定`・`PARSE_ERROR` | ― | ― |
| VALUE_MIN_INT・VALUE_MAX_INT | 下限・上限の整数 | long | 空（SQLiteでNULL） | ― |
| VALUE_MIN_DEC・VALUE_MAX_DEC | 下限・上限の小数 | 正規化した10進数の文字列 | 空（SQLiteでNULL） | ― |
| VALUE_MIN_STATE・VALUE_MAX_STATE | 下限・上限の状態 | 4.3の値 | `-` | ― |
| VALUE_MIN_SOURCE・VALUE_MAX_SOURCE | 値を出したアノテーション | 単純名 | `-` | ― |
| VALUE_MIN_INCLUSIVE・VALUE_MAX_INCLUSIVE | 境界を含むか | `1`/`0` | `-` | ― |
| LENGTH_MIN・LENGTH_MAX | 長さの下限・上限 | 整数 | 空（SQLiteでNULL） | ― |
| SIZE_MIN・SIZE_MAX | 要素数の下限・上限 | 整数 | 空（SQLiteでNULL） | ― |
| DIGITS_INTEGER・DIGITS_FRACTION | 整数部・小数部の桁数 | 整数 | 空（SQLiteでNULL） | ― |
| LENGTH_STATE・SIZE_STATE・DIGITS_STATE | 2つの値をまとめた状態 | `未解決` ＞ `対象外` ＞ `確定` ＞ `-`の強い方 | `-` | ― |
| LENGTH_SOURCE・SIZE_SOURCE・DIGITS_SOURCE | 値を出したアノテーション | 1つ目の値（MIN・INTEGER）側、無ければ2つ目の値側の単純名 | `-` | ― |
| NULL_RULE・NULL_RULE_SOURCE | null可否と、そのアノテーション | 5.12の規則 | `-` | ― |
| HAS_GROUPS・GROUPS_VALUE | `groups`があるか、その値 | `1`/`0`、トリミングした値 | `0`・`-` | ― |
| BIND_REQUIRED・BIND_DEFAULT_VALUE | 引数の結び付けの属性 | トリミングした値 | `-` | ― |
| objectRootId | 型の木の根 | objectの`rootId` | staticフィールド・引数の解析失敗は`-1` | objectの`rootId` |
| isStatic | staticか | `field`：ASTの値（列が無いASTの出力では`0`） | `parameter`行は`0` | ― |
| accessModifier | 修飾子 | `field`：ASTの値 | `parameter`行は`-` | ― |

### 6.5 `type_level_cleaner.csv`

```text
n,filePath,typeName,packageName,outerTypeName,fqn,typeKind,refKind,refIndex,refName,refFqn,constantCount
```

型の並びは、method_levelに型情報行・定数行が現れた順とする。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| n | 行番号 | 1始まり | ― | ― |
| filePath・typeName | 型の位置と名前（修飾後） | ― | ― | 各CSVの`filePath`・`className` |
| packageName | パッケージ | 型情報行の`package` | `-` | ― |
| outerTypeName | 直近の外側の型 | 型情報行の`outer`（修飾後） | `-` | 同じファイルの`typeName` |
| fqn | 完全修飾名 | 5.7.1 | ― | objectの`typeFqn`、`refFqn` |
| typeKind | 型の種別 | 5.7.2 | ― | ― |
| refKind・refIndex・refName | 継承の種類・番号・書かれた名前 | `extends`・`implements`、1始まり、型情報行の値 | `-`・`-1`・`-` | ― |
| refFqn | 継承先の完全修飾名 | 5.7.3で解析対象内の型として特定できたもの | `-` | `fqn` |
| constantCount | 定数行に出力された定数の数 | 整数（ASTの`constantCount`とは別の意味） | `0` | methodの定数行の`SLOT` |

### 6.6 `object_level_cleaner.csv`

```text
n,rootId,nodeId,parentNodeId,depth,filePath,className,methodName,process1,ownerKind,ownerName,argIndex,position,positionIndex,rawType,baseType,typeSimpleName,typeFqn,convModel,typeState,isArray,arrayDepth,isVarArgs,wildcardKind,typeUseAnnotationsRaw,unresolvedReason
```

登録の順は、field_level_cleanerの`field`行 → `parameter`行 → 戻り値とする。

| 列 | 内容 | 値 | 当てはまらないとき | 指す先 |
|---|---|---|---|---|
| n | 行番号 | 1始まり | ― | ― |
| rootId | 持ち主ごとの木の番号 | 1始まり | ― | fieldの`objectRootId` |
| nodeId | ノードの番号 | 全体で1始まりの連番 | ― | ― |
| parentNodeId | 親のノード | ― | 根は`-1` | `nodeId` |
| depth | 深さ | 根は`0` | ― | ― |
| filePath・className | 持ち主の位置 | ― | ― | field・methodの同名の列 |
| methodName・process1 | 持ち主のメソッド | ― | `field`は`-`・`-1` | methodの同名の列 |
| ownerKind | 持ち主の種類 | `field`・`parameter`・`return` | ― | ― |
| ownerName | 持ち主の名前 | フィールド名・引数名・`return` | ― | ― |
| argIndex | 引数の位置 | `parameter`のarg列の番号 | `-1` | fieldの`argIndex` |
| position | 親から見た位置 | `ROOT`・`ELEMENT`・`KEY`・`VALUE`・`TYPE_ARG`（5.14） | ― | ― |
| positionIndex | 同じ親の中の番号 | 1始まり（型引数は何番目か） | ― | ― |
| rawType | 型の文字列 | ― | ― | ― |
| baseType | 基底の名前 | 配列は`[]`、プリミティブはその名前、`void`、クラスは単純名（修飾を除く） | 解析失敗は`-` | ― |
| typeSimpleName | 単純名 | クラスは単純名、それ以外は`baseType` | 解析失敗は`-` | ― |
| typeFqn | 解析対象内の型の完全修飾名 | `typeState=PROJECT_TYPE`のとき | `-` | typeの`fqn` |
| convModel | 言語共通の型 | 5.14 | 解析失敗は`OBJECT` | `lang_data_models`の`conv_model` |
| typeState | 型の状態 | `RESOLVED`・`PROJECT_TYPE`・`UNRESOLVED`・`PARSE_ERROR` | ― | ― |
| isArray・arrayDepth | 配列か、次元 | `1`/`0`、整数 | `0` | ― |
| isVarArgs | 可変長引数の根か | `1`/`0` | `0` | ― |
| wildcardKind | ワイルドカードの種類 | `extends`・`super` | `-` | ― |
| typeUseAnnotationsRaw | 型に付いたアノテーション | 空白で連結 | `-` | ― |
| unresolvedReason | `UNRESOLVED`の理由 | `TYPE_VARIABLE`・`WILDCARD`・`UNKNOWN_TYPE` | `-` | ― |

すべての出力CSVは同じ`outputDir`に置く。AST出力3ファイルとCleaner出力5ファイルは名称が異なるため、同一ディレクトリ内で競合しない。

---

## 7. エラーハンドリング方針

| エラー種別 | 実装上の処理 | プロセス終了コード |
|---|---|---|
| Config読込・パス解決失敗 | `Java AST Cleanerエラー: <内容>`とスタックトレース、`Error......`を出力 | 明示指定なし |
| AST入力CSV・型モデルCSV・アノテーション対応表の読込失敗 | 同上（Cleaner全体を失敗とする） | 明示指定なし |
| アノテーション対応表が存在しない | 標準エラーへ警告を出し、空の対応表で続行 | 正常処理を継続 |
| ClassIdentityで整列できない | そのファイルを修飾せず、標準エラーへ理由を出力して続行 | 正常処理を継続 |
| 引数の構文解析失敗 | method：名前・型・アノテーションを`-`、`constValueState=PARSE_ERROR`。field：`annotationState=PARSE_ERROR`、型の木を作らない（`objectRootId=-1`） | 正常処理を継続 |
| フィールドのアノテーションの構文解析失敗 | `annotationState=PARSE_ERROR`とし、スロット化を行わない | 正常処理を継続 |
| 型の構文解析失敗 | objectに`PARSE_ERROR`のノードを1件作る | 正常処理を継続 |
| forの構文解析失敗 | `controlKind=for`とし、括弧の中をそのまま残す | 正常処理を継続 |
| CSV書込失敗 | Cleaner全体を失敗とする | 明示指定なし |
| 全体成功 | 5CSV出力後`Success!!!!`を表示 | 明示指定なし |

現行`Main`は`System.exit`を使用しないため、成否に応じた終了コード制御は行わない。

---

## 8. ビルド・依存関係

| 種別 | 名称 | バージョン | 用途 |
|---|---|---:|---|
| JDK | Java | 17 | コンパイル・実行 |
| ライブラリ | JavaParser Core | 3.26.1 | 引数・型・アノテーション・制御構造の再解析 |
| ライブラリ | Jackson Databind | 2.17.1 | Config・アノテーション対応表の読込 |
| Maven Plugin | maven-compiler-plugin | 3.13.0 | Java 17コンパイル |
| Maven Plugin | maven-shade-plugin | 3.5.3 | 依存込み実行可能JAR生成 |

メインクラスは`com.ast_tool.cleaner.Main`。classifier `with-dependencies`のfat JARを生成する。

---

## 9. 実行ログ例

成功時：

```text
source_file_level_cleaner.csv: 12行
method_level_cleaner.csv: 85行
field_level_cleaner.csv: 20行
type_level_cleaner.csv: 4行
object_level_cleaner.csv: 31行
Success!!!!
```

行数は見出し行を含む。標準エラーへは、必要に応じて次を出力する。

```text
アノテーションconfigが見つかりません（スロット化を行いません）: <パス>
[ClassIdentity] 同名クラスを修飾しません: <ファイル>（<理由>）
[ClassIdentity] 同名クラスを修飾したファイル数: <件数>
```

失敗時：

```text
Java AST Cleanerエラー: <エラー内容>
<スタックトレース>
Error......
```

---

## 10. 制約・対象外

| 項目 | 内容 |
|---|---|
| 入力形式 | `java_ast`の3CSV契約を前提とする |
| 引数 | method_levelの引数行のarg1～arg20から作る。ASTが出力しない21個目以降の引数は、Cleanerの出力にも含まれない |
| ASTの解釈列 | field_levelの`validationMin`・`validationMax`・`nullable`と`parameter`行は使わない |
| staticフィールド | 行は出力するが、型の木を作らない |
| 型の完全修飾名 | シンボル解決は行わず、TypeIndexの索引の範囲で特定する |
| 型変数・ワイルドカード・特定できない型 | 推測で解決せず`UNRESOLVED`とする |
| 定数参照 | 整数の定数だけを解決する。確定できなければ`未解決`とする |
| JavaParserの言語レベル | 設定しない（JavaParserの既定のまま） |
| DB書込 | 対象外。CSV生成まで |
| Docker | 対象外 |

---

## 11. 確認観点

1. 引用セル、セル内改行、BOM付きのAST CSVの読込。
2. 同名の型が同じファイルにあるときだけclassNameが修飾され、method・source・fieldのclassNameと型情報行の`outer`がそろって書き換わること。
3. ClassIdentityで整列できないファイルが修飾されず、標準エラーへ理由が出ること。
4. importの1件1行への展開と、`isStatic`・`isWildcard`・`importTypeName`・`importMemberName`の分解。
5. 制御構造の`controlKind`・`controlText`～`controlText3`への分解（古典的for・拡張forを含む）。
6. caseの複数ラベル、マルチキャッチの型の`ITEM`行への展開。
7. 引数行・enum行・定数行・型情報行の`SLOT`行への展開と、`slotIndex`（ページ×20＋列番号）。
8. `methodType`・`accessModifier`の語彙ごとの列への展開。
9. 引数がarg列から作られ、`process1`・`argIndex`でオーバーロードを区別できること。
10. 境界値のスロット化（単一値形式・名前付き形式、固定値、文字列の小数、定数式、`knownConstants`、定数参照の解決）。
11. 定数参照の解決順（自身 → 上位の型 → 外側の型 → static import）と、曖昧なときの`未解決`。
12. `groups`付きのアノテーションが`対象外`となり、null可否の判定に使われないこと。
13. null可否の強さの順。
14. 型情報行の`kind`による型の種別と、`kind`が無いときの導出。
15. 完全修飾名の組み立てと、継承先の`refFqn`の特定。
16. primitive、配列、List、Map（`KEY`・`VALUE`）、ワイルドカード、型変数、解析対象内の型（`PROJECT_TYPE`）、可変長引数の型の木。
17. `lang_data_models`に無い型の`UNRESOLVED`・`UNKNOWN_TYPE`。
18. staticフィールドの`objectRootId`が`-1`になること。
19. 戻り値の型の木が、コンストラクタ以外のメソッドについて登録されること。
20. アノテーション対応表が無くても処理が続くこと。
21. AST入力とCleaner出力が同一`outputDir`で共存すること。
22. 実行ディレクトリに依存せず、トップConfig基準でパス解決されること。
