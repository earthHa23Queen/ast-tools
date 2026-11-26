# F303.ツール詳細設計書 別冊1.CSV定義

- システム名：AST-TOOLS
- 対象ツール：`java_ast`、`java_ast_cleaner`
- 文書種別：CSV詳細仕様書
- 作成日：2026-08-14
- 更新日：2026-11-06（実装に合わせて全面改訂。旧7CSVの定義と実CSVの確認結果を除き、CSVをまたぐ事柄を受け持つ構成に変更）
- 文字コード：UTF-8（BOMなし）

---

## 1. 目的

本書は、`java_ast`が出力する3種類のAST CSVと、`java_ast_cleaner`が出力する5種類のCleaner CSVについて、CSVをまたぐ事柄を定義する。

- ファイルの一覧と1行の単位
- 文字・CSVの形式
- 共通のセンチネルと状態の値
- CSV間の関係と対応キー
- `convModel`の値

各CSVの列定義の正は、`ツール詳細設計書_java_ast.md`の第6章と、`ツール詳細設計書_java_ast_cleaner.md`の第6章とする。本書の第4章～第11章は、その表を写したものであり、食い違う場合は設計書を正とする。

---

## 2. CSV全体仕様

### 2.1 ファイル一覧

| 出力元 | CSV | 1行の単位 | 読み込む側 |
|---|---|---|---|
| `java_ast` | `ast_source_file_level.csv` | クラス外(-)行（1ファイル1行）、または型ごとのクラス行 | `java_ast_cleaner` |
| `java_ast` | `ast_method_level.csv` | 構造行・引数行・空ファイル行・enum行・定数行・型情報行 | `java_ast_cleaner` |
| `java_ast` | `ast_field_level.csv` | フィールドの変数1件、または引数1件 | `java_ast_cleaner`（`field`行のみ） |
| `java_ast_cleaner` | `source_file_level_cleaner.csv` | クラス行1件、またはクラス外(-)行のimport 1件（importが無ければ1行） | SQLite |
| `java_ast_cleaner` | `method_level_cleaner.csv` | ASTの行1件の`BASE`、caseのラベル・catchの型1件の`ITEM`、arg列の値1件の`SLOT` | SQLite |
| `java_ast_cleaner` | `field_level_cleaner.csv` | フィールドの変数1件、または引数1件（method_levelのarg列から） | SQLite |
| `java_ast_cleaner` | `type_level_cleaner.csv` | 型1件（継承関係がある型は継承1件ごと） | SQLite |
| `java_ast_cleaner` | `object_level_cleaner.csv` | 型の木のノード1件 | SQLite |

- すべてのCSVは同じ`outputDir`に置く。AST出力3ファイルとCleaner出力5ファイルは名称が異なるため、同一ディレクトリ内で競合しない。
- SQLiteは、Cleaner出力の5ファイルだけを取り込む。

### 2.2 文字・CSV形式

| 項目 | 仕様 |
|---|---|
| 文字コード | UTF-8（BOMなし）。Cleanerは読込時、先頭にBOMがあれば除く |
| 区切り文字 | カンマ`,` |
| ヘッダー | 1行目に必ず出力 |
| 引用 | カンマ、ダブルクォート、CRまたはLFを含む値はダブルクォートで囲む |
| ダブルクォート | CSVセル内では`""`へ二重化する |
| セル内改行 | 引用セル内の値として保持する |
| 行の区切り | AST：行を`\n`でつなぎ、最後の行の後には改行を付けない。Cleaner：OSの改行で各行を終える（最後の行にも付く） |
| 件数の数え方 | `role`などにセル内改行があるため、物理行数（`wc -l`等）はレコード数と一致しない。CSVパーサーで論理行として数える |

### 2.3 共通センチネル

センチネルは列の文脈によって意味が異なる。単独の値だけで判断せず、対象CSVおよび列定義と組み合わせて解釈する。

| 値 | 主な意味 |
|---|---|
| `-` | 文字列の該当なし、未指定、格納対象外 |
| `-1` | 数値の該当なし、参照なし、非適用。ASTの`validationMin`・`validationMax`では、アノテーションが無い・数値化できない・実際の値が`-1`の3つを区別できない（Cleanerでは状態の列で区別する） |
| `0` | 件数ゼロ、未使用の座標（`process2`～`process9`）、boolean相当の偽 |
| 空文字 | AST：field_levelの`field`行の`methodName`、空ファイル行の`processContent`。Cleaner：field_level_cleanerの数値のスロットの列（SQLiteでNULLとして扱う） |
| `記載なし` | `role`でJavadocが無い |

### 2.4 状態の値

| 区分 | 値 | 意味 | 使う列 |
|---|---|---|---|
| 解決の状態 | `-`・`確定`・`未解決`・`対象外` | 該当なし／値が確定した／確定できなかった（推測で補わない）／`groups`付きのため境界値として扱わない | field_level_cleanerの`*_STATE`、method_level_cleanerの`constValueState` |
| 解析の失敗 | `PARSE_ERROR` | 構文解析できなかった | field_level_cleanerの`annotationState`、method_level_cleanerの`constValueState`、object_level_cleanerの`typeState` |
| 型の状態 | `RESOLVED`・`PROJECT_TYPE`・`UNRESOLVED`・`PARSE_ERROR` | 対応表で決まった／解析対象内の型／特定できない／解析できなかった | object_level_cleanerの`typeState` |
| 未解決の理由 | `TYPE_VARIABLE`・`WILDCARD`・`UNKNOWN_TYPE`・`-` | 型変数／ワイルドカード／それ以外の特定できない型／理由なし | object_level_cleanerの`unresolvedReason` |

---

## 3. CSV間の関係と対応キー

### 3.1 CSV間の関係

```mermaid
flowchart LR
    S["ast_source_file_level.csv"] --> SC["source_file_level_cleaner.csv"]
    S -->|import| T["type_level_cleaner.csv"]
    M["ast_method_level.csv"] --> MC["method_level_cleaner.csv"]
    M -->|引数行のarg列| FC["field_level_cleaner.csv"]
    M -->|型情報行・定数行| T
    M -->|引数行のreturnType| O["object_level_cleaner.csv"]
    F["ast_field_level.csv"] -->|field行| FC
    FC -->|フィールド・引数の型| O
    L["lang_data_models.csv"] --> O
    A["annotation_config.json"] --> FC
```

- 3つのAST CSVは、出力の前にClassIdentityで同名の型の`className`を修飾してから使う（ASTのCSVそのものは変更しない）。
- importと型情報行・定数行から組み立てた型の索引（TypeIndex）は、field_level_cleanerの定数参照の解決と、object_level_cleanerの型の特定にも使う。

### 3.2 対応キー

#### 3.2.1 メソッド・コンストラクタ

```text
filePath + className + process1
```

- `methodName`は可読性と照合に使うが、オーバーロードがあるため単独では一意にならない。
- AST CSVでは、同じファイルに同名の型があると`className`がぶつかり得る。Cleaner CSVでは、ClassIdentityの修飾によって一意になる（整列できずに修飾しなかったファイルを除く）。
- 特殊行（enum行・定数行・型情報行）の`process1`と`methodName`は、代表値を借りたものであり、メソッドのキーとして使わない。特殊行の所属は`filePath + className`で判断する。

#### 3.2.2 引数

| CSV | キー |
|---|---|
| `ast_method_level.csv`の引数行 | `filePath + className + process1` ＋ `arg{N}`の`N` |
| `method_level_cleaner.csv`の`SLOT`（`rowKind=argument`） | `filePath + className + process1 + slotIndex` |
| `field_level_cleaner.csv`の`parameter`行 | `filePath + className + process1 + argIndex` |
| `object_level_cleaner.csv`（`ownerKind=parameter`） | `filePath + className + process1 + argIndex` |

`slotIndex`・`argIndex`は、どれも`arg{N}`の`N`と一致する。ASTのfield_levelの`parameter`行は`process1`と引数の位置を持たないため、Cleanerは使わない。

#### 3.2.3 型の木

```text
field_level_cleaner.objectRootId
    ↓
object_level_cleaner.rootId（parentNodeId=-1、position=ROOT のノード）
```

- `objectRootId=-1`は、型の木が無いことを表す。
- 戻り値の木を指す列は無い。`object_level_cleaner`の`ownerKind=return`と`filePath + className + process1`で、メソッドの引数行に対応づける。
- 子ノードは`parentNodeId`で親の`nodeId`を指す。

#### 3.2.4 型

| 対応 | キー |
|---|---|
| 型と各CSVの行 | `type_level_cleaner`の`filePath + typeName` ↔ Cleaner CSVの`filePath + className` |
| 解析対象内の型 | `object_level_cleaner.typeFqn` ↔ `type_level_cleaner.fqn` |
| 継承先 | `type_level_cleaner.refFqn` ↔ `type_level_cleaner.fqn` |
| 外側の型 | `type_level_cleaner.outerTypeName` ↔ 同じ`filePath`の`type_level_cleaner.typeName` |

#### 3.2.5 ファイル

```text
source_file_level_cleaner.filePath（directoryPath + "/" + fileName）
    ↕
method_level_cleaner / field_level_cleaner / type_level_cleaner / object_level_cleaner の filePath
```

`ast_source_file_level.csv`は`filePath`列を持たない。`directoryPath`（末尾の`/`を除く）と`fileName`から組み立てると、AST・Cleanerの`filePath`と一致する。

#### 3.2.6 定数

`method_level_cleaner.csv`の定数行の`SLOT`（`rowKind=const`）は、`filePath + className`で型に属する。`type_level_cleaner.constantCount`は、その型の定数行の`SLOT`の数と一致する（`ast_source_file_level.csv`の`constantCount`とは別の意味）。

---

## 4. `ast_source_file_level.csv`

列定義の正は`ツール詳細設計書_java_ast.md`の6.1とする。表の中の節番号（5.3.4など）は、同じ設計書の節を指す。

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

---

## 5. `ast_method_level.csv`

列定義の正は`ツール詳細設計書_java_ast.md`の6.2とする。表の中の節番号（5.3.4など）は、同じ設計書の節を指す。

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

---

## 6. `ast_field_level.csv`

列定義の正は`ツール詳細設計書_java_ast.md`の6.3とする。表の中の節番号（5.3.4など）は、同じ設計書の節を指す。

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

## 7. `source_file_level_cleaner.csv`

列定義の正は`ツール詳細設計書_java_ast_cleaner.md`の6.2とする。表の中の節番号（5.14など）は、同じ設計書の節を指す。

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

---

## 8. `method_level_cleaner.csv`

列定義の正は`ツール詳細設計書_java_ast_cleaner.md`の6.3とする。表の中の節番号（5.14など）は、同じ設計書の節を指す。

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

---

## 9. `field_level_cleaner.csv`

列定義の正は`ツール詳細設計書_java_ast_cleaner.md`の6.4とする。表の中の節番号（5.14など）は、同じ設計書の節を指す。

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

---

## 10. `type_level_cleaner.csv`

列定義の正は`ツール詳細設計書_java_ast_cleaner.md`の6.5とする。表の中の節番号（5.14など）は、同じ設計書の節を指す。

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

---

## 11. `object_level_cleaner.csv`

列定義の正は`ツール詳細設計書_java_ast_cleaner.md`の6.6とする。表の中の節番号（5.14など）は、同じ設計書の節を指す。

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

---

## 12. `convModel`の値

`convModel`は、object_level_cleanerの型のノードごとに付く言語共通の型である。決め方は`ツール詳細設計書_java_ast_cleaner.md`の5.14による。

| 値 | 付け方 |
|---|---|
| `BOOLEAN`・`CHAR`・`COLLECTION`・`DATE`・`DATETIME`・`DECIMAL`・`FILE`・`MAP`・`NUMBER`・`SET`・`STRING` | `lang_data_models.csv`（`language=java`）の`conv_model`の値。型の名前、または基底名で対応表に当たったもの。配列は対応表の`[]`の値（無ければ`COLLECTION`） |
| `VOID` | Cleanerが付ける。`void` |
| `ENUM` | Cleanerが付ける。解析対象内の型で、種別が`ENUM`のもの |
| `OBJECT` | Cleanerが付ける。ワイルドカード、型変数、解析対象内のenum以外の型、特定できない型、解析できなかった型 |

`convModel=OBJECT`だけでは、解析対象内の型か、特定できない型かを判断できない。`typeState`・`unresolvedReason`と組み合わせて判断する。
