# ツール詳細設計書

- システム名：AST-TOOLS
- ツール名：java_test_library（junit-common-library）
- 作成日：2026-08-13
- 更新日：2026-10-04（実装に合わせて全面改訂。`junit-common-library-詳細設計書.md` の内容を統合）
- 対応言語：Java 17
- 配置場所：Java/java_test_library/
- Maven座標：com.ast_tool:junit-common-library:0.1.0

---

## 1. 概要

### 1.1 目的

テストデータ指示CSV（Instruction CSV。SQLite の `test_data_instruction.csv`）を JUnit の実行時に読み込み、鏡の原理の X・Y・Z 軸または NORMAL 規則に従って、Java のテスト実行値を決定論的に生成する共通ランタイムライブラリである。

- 具体値は事前の CSV へ焼き込まず、JUnit の実行時に確定する。
- 生成した値は Evidence CSV へ記録し、再試験では Evidence の実測値をそのまま Replay できる。
- 値を作れない・渡せないとき（型や言語の性質による）は例外にせず、状態 `UNREPRESENTABLE` を理由付きで返す。危険なファイルを作らなかったときは状態 `BLOCKED` を返す。テストをスキップするかどうかは、生成された JUnit 側が決める。
- 依存先のモックを、応答を指定していない呼び出しで止まる形で作る部品（`StrictMocks`）を持つ。

本ライブラリは Java 専用のランタイムである。`convModel` は Java の型体系そのものではなく、複数の言語で共有する独自の正規化データモデルとして扱い、Java ランタイムは `convModel` と `referenceType` から Java の具体型を決める。

### 1.2 処理の全体像

```text
Instruction CSV を読み込む
    ↓
CaseNo + dataId で Instruction を索引化
    ↓
生成 JUnit が getValue(caseNo, dataId, type) を呼ぶ
    ↓
build（1回目だけ）
    ├─ GENERATE
    │    ├─ FILE        … ファイルの名前・中身を決める（安全弁を含む）
    │    ├─ コンテナ    … 要素数を決め、子 Instruction から要素を作る
    │    └─ scalar      … FIXED → Mirror X/Y/Z → NORMAL の順で値を決める
    └─ REPLAY
         └─ CaseNo + dataId + elementIndex で Evidence から値を復元する
    ↓
materialize：要求された Java 型へ変換する（コンテナ・ファイルの組み立てを含む）
    ↓
TestValue<T>（状態 + 値）を返す。1回目なら Evidence CSV へ記録する
    ↓
生成 JUnit が状態を確かめ、値を SUT へ渡し、オラクルで判定する
```

### 1.3 実行タイミング

JUnit のテスト実行中に、生成 JUnit（または手書きの JUnit）からライブラリの API として使う。独立したエントリーポイントや実行シェルは持たない。

```text
テストクラスの開始（fixture）
    ↓
TestDataRuntime を構築（fromSystemProperties または Builder）
    ↓
テストケースごとに getValue → 状態の確認 → SUT 実行 → assertion / verify
    ↓
テストクラスの終了で close
```

### 1.4 ビルドと利用

```bash
cd Java/java_test_library
mvn test
mvn install
```

対象プロジェクトでは、テスト用の依存として `com.ast_tool:junit-common-library` を1つ追加する。JUnit Jupiter と Mockito は、本ライブラリの依存として推移的に入る（§14）。対象プロジェクトへソースをコピーすることはしない。

---

## 2. 責務の境界

### 2.1 本ライブラリが行う

1. Instruction CSV の読み込みと、`CaseNo + dataId` による Instruction の解決
2. GENERATE / REPLAY の切り替え
3. Mirror X・Y・Z（とその組み合わせ）、FIXED、NORMAL による値の生成
4. Java の scalar / value 型への変換
5. Java の Collection・配列・Set・Map の生成（入れ子を含む）と、要素の値の生成
6. ファイル（FILE）の生成と、`File`・`Path`・`MultipartFile` への変換
7. 危険なファイルの安全弁
8. NULL・EMPTY・VALUE の区別と、UNREPRESENTABLE・BLOCKED の状態の返却
9. Evidence CSV の出力と、Replay CSV の読み込み
10. 応答を指定していない呼び出しで止まるモックの生成
11. 未知の ID・壊れた Instruction・欠けた Replay データの即時失敗

### 2.2 本ライブラリが行わない

1. テスト仕様書の生成、Mirror ID の選択、候補の検証、targetId の検証
2. 対象プロジェクト固有の DTO / Object の生成（constructor・setter・builder・factory の解析を含む）
3. SUT の呼び出し
4. assertion / オラクルの生成と判定、期待結果の推論
5. テストのスキップの判断（状態を返すだけで、スキップは生成 JUnit が行う）
6. 1つのコンテナの中で「第1要素は正常、第2要素は異常」のようなシナリオの意味付け
7. ループの継続・中断・途中の異常などの制御フローのシナリオ

### 2.3 対象プロジェクトへの依存の境界

```text
汎用（ランタイムが扱う）
────────────────────────────────
CaseNo / dataId（フィールドの経路を含む）
convModel / referenceType
Mirror ID
validationMin / validationMax / 含む・含まない / 小数部の桁数
nullable / fixedValue / referenceValues
scalar の値の生成
Collection / 配列 / Set / Map の生成
FILE の生成
Evidence / Replay
────────────────────────────────
ここを越えない
────────────────────────────────
対象プロジェクトの DTO クラス
constructor / setter / builder / factory
入れ子の DTO の組み立て
SUT の呼び出し
シナリオ固有の要素の並べ方
```

`request.address.city` のような dataId は、ランタイムにとっては検索のキーにすぎない。`new Address()` や `request.setAddress(...)` は生成 JUnit が書く。`items[]`・`mapping{key}`・`mapping{value}` もランタイムにとっては Instruction の dataId であり、対象プロジェクトの DTO の構造とは区別する。

### 2.4 コンテナの観点と要素の値の観点

コンテナそのものの観点（要素数など）と、要素の中の値の観点は分ける。

```text
items     TARGET   … テストの観点はコンテナ側（例：要素数）
items[]   NORMAL   … 要素には NORMAL の値を入れる

items     NORMAL
items[]   TARGET   … テストの観点は要素の値の側
```

要素の型をランタイムで作れないコンテナ（子 Instruction が無いもの）は、要素数だけを `getContainerSize`（§4.3.1）で返し、要素は生成 JUnit が作る。

「要素1は正常、要素2は異常、要素2で処理が止まり、要素3は処理されない」のようなテストは、コンテナに値を入れることではなく、ループの途中で異常が起きたときの制御を確かめるシナリオである。必要な値をランタイムから複数取得して並べるのは、生成 JUnit の責務とする。

---

## 3. ディレクトリ構成

```text
Java/java_test_library/
├── pom.xml
├── README.md
└── src/
    ├── main/
    │   ├── java/com/ast_tool/junit/common/
    │   │   ├── TestDataRuntime.java          … 入口（Facade）
    │   │   ├── TestValue.java                … getValue の戻り値（状態 + 値）
    │   │   ├── container/
    │   │   │   ├── ContainerFactory.java     … Java のコンテナの実装クラスへの組み立て
    │   │   │   ├── ContainerSizeResolver.java … 要素数の決定
    │   │   │   └── JavaReferenceTypeResolver.java … referenceType から Java の型を決める
    │   │   ├── converter/
    │   │   │   └── RuntimeValueConverter.java … scalar の型変換
    │   │   ├── evidence/
    │   │   │   └── TestDataEvidenceRecorder.java
    │   │   ├── file/
    │   │   │   ├── FileValueGenerator.java   … ファイルの名前・中身の生成
    │   │   │   ├── FilePlan.java
    │   │   │   ├── FileConverter.java        … File / Path / MultipartFile への変換
    │   │   │   ├── OfficeFiles.java          … Office の見本の読み込み
    │   │   │   └── SafetyValve.java          … 危険なファイルの安全弁
    │   │   ├── generator/
    │   │   │   ├── MirrorValueResolver.java  … 軸の組み合わせの解決
    │   │   │   ├── MirrorXValueGenerator.java
    │   │   │   ├── MirrorYValueGenerator.java
    │   │   │   ├── MirrorZValueGenerator.java
    │   │   │   ├── NormalValueGenerator.java
    │   │   │   ├── MirrorCombinations.java   … 定義された軸の組み合わせ
    │   │   │   ├── Notation.java             … 数値の表記（X + 数値の Y）
    │   │   │   ├── GeneratorSupport.java
    │   │   │   └── MirrorId.java
    │   │   ├── mock/
    │   │   │   ├── StrictMocks.java
    │   │   │   ├── StrictAnswer.java
    │   │   │   └── UnstubbedCallError.java
    │   │   ├── model/
    │   │   │   ├── TestDataInstruction.java / TestDataKey.java
    │   │   │   ├── TestDataEvidence.java / TestDataEvidenceKey.java
    │   │   │   ├── GeneratedValue.java / ValueState.java
    │   │   │   ├── DataRole.java / TestDataMode.java
    │   │   │   ├── UnrepresentableReason.java / UnrepresentableValueException.java
    │   │   │   └── FileBlockedException.java
    │   │   ├── reader/
    │   │   │   ├── TestDataCsvReader.java
    │   │   │   └── TestDataReplayReader.java
    │   │   └── util/
    │   │       └── CsvUtil.java
    │   └── resources/mirror-samples/office/  … Office の見本16ファイル
    └── test/java/com/ast_tool/junit/common/  … 自動テスト（§15）
```

`UnrepresentableValueException` と `FileBlockedException` はランタイムの内部だけで使い、生成 JUnit には届かない（`TestValue` の状態に変換する）。

---

## 4. 公開API

### 4.1 構築（Builder）

```java
try (TestDataRuntime testData = TestDataRuntime.builder()
        .instructionCsv(Path.of("test_data_instruction.csv"))
        .evidenceOutputCsv(Path.of("test_data_evidence.csv"))
        .mode(TestDataMode.GENERATE)
        .build()) {
    ...
}
```

| Builder の項目 | 型 | 必須 | 説明 |
|---|---|---|---|
| `instructionCsv` | Path | 常に必須 | Instruction CSV |
| `evidenceOutputCsv` | Path | 任意 | Evidence の出力先。未指定なら記録しない |
| `replayInputCsv` | Path | REPLAY のとき必須 | 復元元の Evidence CSV |
| `mode` | TestDataMode | 任意 | 既定は `GENERATE` |
| `fileDir` | Path | 任意 | FILE の書き出し先（§6.7） |
| `safetyValve` | SafetyValve | 任意 | 安全弁。未指定ならシステムプロパティから作る |

### 4.2 構築（システムプロパティ）

`TestDataRuntime.fromSystemProperties()` は次のシステムプロパティを使う。

| プロパティ | 必須 | 説明 |
|---|---|---|
| `testDataFile` | 常に必須 | Instruction CSV |
| `testDataEvidenceFile` | 任意 | Evidence の出力先 |
| `testDataReplayFile` | REPLAY のとき必須 | Replay の入力 CSV |
| `testDataMode` | 任意 | `generate` または `replay`。未指定は GENERATE |
| `testDataFileDir` | 任意 | FILE の書き出し先 |
| `testDataFileLock` | 任意 | 安全弁のロックファイルのパス（§6.7.4） |
| `testDataFileAllow` | 任意 | 安全弁の許可ファイルのパス（§6.7.4） |

```bash
mvn test \
  -DtestDataMode=generate \
  -DtestDataFile=/path/to/test_data_instruction.csv \
  -DtestDataEvidenceFile=/path/to/test_data_evidence.csv
```

### 4.3 `TestDataRuntime` の公開メソッド

| メソッド | 戻り値 | 説明 |
|---|---|---|
| `builder()` | Builder | 構築用の Builder を返す |
| `fromSystemProperties()` | TestDataRuntime | システムプロパティから構築する |
| `getValue(caseNo, dataId, type)` | `TestValue<T>` | Instruction を解決し、指定の Java 型の値を状態とともに返す（`synchronized`） |
| `getContainerSize(caseNo, dataId)` | `TestValue<Integer>` | コンテナ（COLLECTION・SET・MAP）の要素数だけを返す。子 Instruction は読まない（§4.3.1。`synchronized`） |
| `getInstruction(caseNo, dataId)` | TestDataInstruction | 読み込んだ Instruction を返す |
| `mode()` | TestDataMode | 実行モードを返す |
| `close()` | void | 保持するリソースが無いため何もしない |

**同じ値の2回目の取得**：同じ `CaseNo + dataId` を2回目に取得すると、1回目に作った元の値（コンテナなら子の構造を含む）を使い、新しい Java のオブジェクトとして返す。要素の番号は進めず、Evidence も追記しない。値の取得は同時に1つだけ行う。

#### 4.3.1 要素数だけの取得（`getContainerSize`）

要素の型をランタイムで作れないコンテナ（要素が DTO・インターフェース・型変数などで、SQLite が子 Instruction を出力しないもの。一覧は `test_data_container_no_child.csv`）のために、要素数だけを返す。要素は生成 JUnit が作る（§2.2 の DTO と同じ考え方）。

| 状態 | 値 |
|---|---|
| `VALUE` | 要素数（1以上） |
| `EMPTY` | 0 |
| `NULL` | null（コンテナ自体が null） |
| `UNREPRESENTABLE` | 要素数を決められない（境界が無い、負の要素数など。§8） |

- 要素数は `getValue` と同じ規則（§6.3.3）で決める。子 Instruction は読まない。
- convModel が COLLECTION・SET・MAP でない行は例外。
- Evidence には、コンテナの行を1行だけ記録する（`actualLength` が要素数）。REPLAY では、その行から要素数を戻す。
- 同じ `CaseNo + dataId` を先に `getValue` で取得していれば、その要素数を返す。`getContainerSize` の後に `getValue` を呼ぶと例外（要素を作っていないため）。1つのコンテナには、どちらか一方だけを使う。

### 4.4 `TestValue<T>`

| メソッド | 説明 |
|---|---|
| `state()` | 状態（下表） |
| `isUsable()` | VALUE・NULL・EMPTY なら true、UNREPRESENTABLE・BLOCKED なら false |
| `value()` | 値を返す。`isUsable()` が false のときは `IllegalStateException`（扱わずに null として渡ってしまうことを防ぐ） |
| `reason()` | UNREPRESENTABLE のときの理由（`UnrepresentableReason`）。それ以外は null |
| `detail()` | UNREPRESENTABLE・BLOCKED のときの詳細。それ以外は空 |

| 状態 | 意味 |
|---|---|
| `VALUE` | 値あり |
| `NULL` | null を意図して渡す（Instruction が値なしの NO_VALUE のときも NULL として返す） |
| `EMPTY` | 空文字・空のコンテナ |
| `UNREPRESENTABLE` | 要求された Java 型で値を作れない・渡せない（§8） |
| `BLOCKED` | 危険なファイルを、許可されていないため作らなかった（§6.7.4） |

UNREPRESENTABLE（型で届かない）と BLOCKED（安全弁で止めた）は、スキップの理由として区別できるように分けている。

### 4.5 `StrictMocks`

| メソッド | 説明 |
|---|---|
| `StrictMocks.mock(Class<T>)` | 応答を指定していない呼び出しで `UnstubbedCallError` を投げるモックを作る |
| `StrictMocks.mock(Class<T>, String name)` | 同上。名前付き |

詳細は §12。

---

## 5. Instruction CSV

### 5.1 列

```text
CaseNo,dataId,targetId,dataRole,convModel,mirrorX,mirrorY,mirrorZ,validationMin,validationMax,validationMinInclusive,validationMaxInclusive,validationFraction,nullable,referenceType,fixedValue,referenceValues
```

| 列 | 説明 |
|---|---|
| `CaseNo` | テストケース番号 |
| `dataId` | 実行データの住所（引数名 + 木の位置。例：`request.dbName`、`items[]`、`mapping{key}`） |
| `targetId` | テスト対象の住所 |
| `dataRole` | `TARGET` / `NORMAL` / `FIXED`。空・`-` は NORMAL |
| `convModel` | 言語共通の型モデル（§5.3） |
| `mirrorX` / `mirrorY` / `mirrorZ` | Mirror ID。`n:ID` の数値の接頭辞を付けてもよい（最初の `:` より後を使う）。未指定は `-` |
| `validationMin` / `validationMax` | 最小・最大（値・長さ・要素数・桁数）。未定義は `-` または `-1` |
| `validationMinInclusive` / `validationMaxInclusive` | `1` = 含む、`0` = 含まない、`-` = 指定なし（含む） |
| `validationFraction` | DECIMAL の小数部の桁数。未定義は `-` |
| `nullable` | `1`・`true`・`yes` なら true、それ以外は false |
| `referenceType` | Java の型の式（例：`List<String>`、`String[]`） |
| `fixedValue` | FIXED のときの値 |
| `referenceValues` | enum の列挙子など。` / ` 区切り |

- 一意のキーは `CaseNo + dataId`。重複すると読み込みで失敗する。
- 必要な列が1つでも無いと失敗する。全セルが空の行は読み飛ばす。
- 先頭の BOM、CRLF・LF、引用符で囲んだセル（中の改行・`""` を含む）を扱う。

### 5.2 構造化した dataId

SQLite はコンテナを次の dataId の構造で出力し、ランタイムはこれでコンテナの根と子 Instruction を結び付ける。

```text
Collection / 配列 / Set：  items     items[]
Map：                       mapping   mapping{key}   mapping{value}
入れ子：                    rows   rows[]   rows[]{key}   rows[]{value}
```

### 5.3 convModel

| 分類 | convModel |
|---|---|
| scalar | `STRING` `CHAR` `NUMBER` `DECIMAL` `BOOLEAN` `DATE` `DATETIME` `ENUM` |
| コンテナ | `COLLECTION`（List・Queue・Deque・配列）、`SET`、`MAP` |
| ファイル | `FILE` |
| 値なし | `-`・空（NORMAL では NO_VALUE） |

Java の具体的なコンテナ型は `referenceType` で決める（§7.2）。`convModel` の意味を Java の型体系へ寄せることはしない。

### 5.4 値を決める順序

GENERATE のとき：

```text
FIXED（dataRole = FIXED なら fixedValue）
 ↓
Mirror X / Y / Z（§6.1 の組み合わせ）
 ↓
NORMAL
```

REPLAY のとき：Evidence の実測値だけを使う（§10）。

---

## 6. 値の生成（GENERATE）

### 6.1 軸の組み合わせ（scalar）

軸の役割は、Y が長さ・数・桁数、X が文字の種類（数値では表記）、Z が意味・形式・パターンである。

| 指定された軸 | 生成のしかた |
|---|---|
| なし | NORMAL（§6.5） |
| X のみ | X の種（§6.2）。STRING・CHAR は種を `validationMin`〜`validationMax` に収める（短ければ繰り返し、長ければ切る）。それ以外の convModel は種のまま |
| Y のみ | §6.3 |
| Z のみ | §6.4 |
| X + Y | STRING・CHAR：X の種を Y の長さまで繰り返す。NUMBER・DECIMAL：Y の値（または Y の桁数）を X の表記で書く（§6.1.1）。それ以外の convModel は定義なし |
| X + Z | `z_x_element.csv` の組だけ。Z のパターンの可変部分に X の種を入れる（§6.1.2） |
| Y + Z | `z_x_element.csv` で「Yあり」の Z だけ。Z のパターンを保ったまま Y の長さに合わせる（§6.1.2） |
| X + Y + Z | X + Z と Y + Z の両方の条件を満たすときだけ |

定義の無い組み合わせは、推測せず失敗する（`IllegalStateException`）。

#### 6.1.1 数値の表記（X + 数値の Y）

| X の ID | 表記 |
|---|---|
| `hw_integer` `hw_float` `hw_decimal_system` `hw_numeric_value` `hw_numeric_char` `numeric_integer` `numeric_decimal` `numeric_decimal_system` `numeric_root` | 10進（半角） |
| `fw_integer` `fw_float` `fw_decimal_system` `fw_numeric_value` `fw_numeric_char` | 10進（全角） |
| `hw_binary` `numeric_binary` / `fw_binary` | 2進（半角／全角） |
| `hw_octal` `numeric_octal` / `fw_octal` | 8進（半角／全角） |
| `hw_hex` `numeric_hex` / `fw_hex` | 16進（半角／全角） |

2進・8進・16進では小数を書けないため、小数の値は UNREPRESENTABLE（`NOT_CONVERTIBLE`）になる。Y が桁数（`digit_*`）のときは、桁の文字列を X の幅（半角・全角）で書く。

#### 6.1.2 定義された組み合わせ

| Z | 組み合わせられる X | Y と組み合わせるときの埋め文字 |
|---|---|---|
| `sql` `os_command` `html/script` | `hw_escape` | （Y とは組み合わせない） |
| `half-width@` | `hw_at_sign` | `a` |
| `full-width@` | `fw_at_sign` | `a` |
| `phone_with_hyphen` `postal_with_hyphen` | `hw_hyphen` | `0` |
| `space` | `hw_space` `fw_space` | （Y とは組み合わせない） |
| `surrogate_pair` | `fw_surrogate` | （Y とは組み合わせない） |
| `environment-dependent_character` | `fw_env_dependent` | （Y とは組み合わせない） |

Y + Z では、Y の長さがパターンより長ければ埋め文字を前に足し、短ければパターンの末尾を残す。ファイルに関わる組（`csv_*`・`filename_*`・`file_security_*`）は、FILE の生成の中で扱う（§6.7）。

### 6.2 Mirror X

- `mirror_x_axis.csv` の全 x_id に種（決まった文字列）を持つ。ただし `filedata_root` の配下（文字コード・拡張子）はファイルの属性なので、FILE の生成で扱う（§6.7）。
- 記号の葉は、x_name の末尾に書かれた1文字を種にする（例：`hw_comma` → `,`、`fw_yen_sign` → `￥`）。
- そのほかの葉は決まった種を持つ（例：`hw_alphanum` → `A1`、`fw_kanji_common` → `日本語`、`hw_datetime` → `2000-01-01T00:00:00`、`fw_surrogate` → `𠮷`）。
- 根・枝の ID は、配下の葉の先頭の1文字をカタログの順（n）に並べたものを種にする。
- `hw_hiragana`（半角ひらがな）は文字として存在しないカタログの誤りのため、半角カタカナと同じ種（`ｱｲｳ`）を使う。
- 種の表はカタログから作ってコードに持つ。カタログが変わったら作り直す（種のマスタは作らない）。
- 未知の ID は推測せず失敗する。

### 6.3 Mirror Y

#### 6.3.1 長さ・値の範囲（`length_*`、scalar）

| ID | STRING・CHAR | NUMBER・DECIMAL |
|---|---|---|
| `length_null` | NULL | NULL |
| `length_empty` | EMPTY | EMPTY |
| `length_min` | `A` を validationMin 文字 | 最小値（含まないなら最小値 + 刻み） |
| `length_min_minus_1` | `A` を validationMin − 1 文字 | 最小値 − 刻み（含まないなら最小値そのもの） |
| `length_max` | `A` を validationMax 文字 | 最大値（含まないなら最大値 − 刻み） |
| `length_max_plus_1` | `A` を validationMax + 1 文字 | 最大値 + 刻み（含まないなら最大値そのもの） |
| `length_normal_mid` | 中間の長さ（両方あれば min + (max − min) / 2、min だけなら max(min, 1)、max だけなら max / 2、どちらも無ければ NORMAL） | 中間の値（両方あれば (min + max) / 2、片方だけならその値、どちらも無ければ NORMAL） |

- 刻みは NUMBER なら 1。DECIMAL なら 10^−validationFraction、validationFraction が無いときは境界の値の小数の桁から決める（例：0.5 → 0.1、0 → 1）。
- 数値は末尾の0を除いて書く。
- そのほかの convModel では、境界の ID は失敗し、`length_normal_mid` は NORMAL になる。

#### 6.3.2 桁数（`digit_*`、NUMBER・DECIMAL だけ）

| ID | 値 |
|---|---|
| `digit_null` | NULL |
| `digit_min` / `digit_min_minus_1` / `digit_max` / `digit_max_plus_1` | 整数部が指定の桁数の `1` の並び（例：3桁 → `111`） |
| `digit_normal_mid` | 中間の桁数（最小は1桁）。境界が無ければ NORMAL |

DECIMAL で validationFraction があれば、小数部にその桁数の `1` を付ける（例：`111.11`）。

#### 6.3.3 要素数（`array_length_*`、コンテナ）

| ID | 要素数 |
|---|---|
| `array_length_null` | コンテナそのものが NULL |
| `array_length_empty` | 0（EMPTY） |
| `array_length_min` | validationMin |
| `array_length_min_minus_1` | validationMin − 1 |
| `array_length_max` | validationMax |
| `array_length_max_plus_1` | validationMax + 1 |
| `array_length_normal_mid` | 3 を validationMin〜validationMax に収めたもの |
| Y の指定なし | 同上（原則3要素） |

3要素を基本にするのは、1要素を包んだだけでなく、繰り返しの処理を実際に複数回通すためである。コンテナの根に X・Z を指定することは定義なし（X・Z は要素に指定する）。

#### 6.3.4 ファイル名の長さ・ファイル容量

`filename_*`・`filevolume_*` は FILE の生成で扱う（§6.7）。

#### 6.3.5 境界が無いとき

境界の値が必要な ID で validationMin・validationMax が定義されていなければ UNREPRESENTABLE（`BOUNDARY_UNDEFINED`）、長さ・要素数が負になれば UNREPRESENTABLE（`NEGATIVE_SIZE`）を返す。

### 6.4 Mirror Z

`mirror_z_axis.csv` の全 z_id を扱う。ただし filetype の分類（`filedata_*`・`filename_*`・`csv_*`・`excel_*`・`file_*`）は FILE の生成で扱う（§6.7）。

| 分類 | ID → 値 |
|---|---|
| 文字の構成 | `half-width_only` → `ABC123`、`full-width_only` → `ＡＢＣ１２３`、`letters_only` → `AbCd`、`numbers_only` → `1234`、`symbols_only` → `!@#$`、`mixed_half-width_and_full-width` → `AＢ1２`、`alphanumeric_mix` → `Ab12`、`chaotic_mix` → `AＢ1２!＠漢` |
| 数値 | `integer_positive` → `1`、`integer_negative` → `-1`、`integer_zero` → `0`、`decimal_positive` → `1.5`、`decimal_negative` → `-1.5`、`decimal_repeating` → `0.3333333333333333` |
| 数値の書式 | `zero-padding_enabled` → `0001`、`zero-padding_disabled` → `1`、`sign_indication_plus_sign_included` → `+1`、`sign_indication_minus_sign_included` → `-1`、`exponential_notation` → `1E3`、`comma-separated` → `1,000` |
| 範囲 | `valid_value`・`within_valid_range` → NORMAL、`invalid_value` → `__INVALID__`、`out_of_range` → 最大値 + 1（最大値が無ければ最小値 − 1。どちらも無ければ UNREPRESENTABLE `BOUNDARY_UNDEFINED`） |
| 日時 | `leap_year` → `2000-02-29`、`zero_padded` → `2000-01-01T01:02:03`、`not_zero_padded` → `2000-1-1T1:2:3`、`with_time_zone` → `2000-01-01T00:00:00+09:00`、`without_time_zone` → `2000-01-01T00:00:00` |
| UNIX 時刻 | `unix_timestamp__seconds` → `946684800`、`__milliseconds` → `946684800000`、`__negative` → `-1`、`__32_bit_boundary` → `2147483647` |
| Excel のシリアル値 | `excel_serial__integer` → `36526`、`__decimal` → `36526.5`、`__negative` → `-1`、`__feb_29_1900_bug` → `60` |
| 業務の形式 | `half-width@` → `user@example.com`、`full-width@` → `user＠example.com`、`invalid_domain` → `user@invalid_domain`、`phone_with_hyphen` → `03-1234-5678`、`phone_without_hyphen` → `0312345678`、`postal_with_hyphen` → `123-4567`、`postal_without_hyphen` → `1234567`、`insufficient_length` → `1` |
| 列挙 | `within_definition` → referenceValues の先頭（無ければ失敗）、`outside_the_definition` → `__OUTSIDE_DEFINITION__` |
| 特殊な文字 | `space` → 半角空白、`surrogate_pair` → `😀`、`environment-dependent_character` → `①`、`character_with_mapping_differences` → `髙`、`control_character_null` → U+0000 |
| インジェクション | `sql` → `' OR '1'='1`、`os_command` → `echo mirror_test`、`html/script` → `<script>alert(1)</script>`、`mathematical_formula` → `=1+1` |
| 値なし | `db_null`・`null` → NULL、`empty` → EMPTY、`undefined` → `__UNDEFINED__` |

可変部分を持つ Z（`half-width@`・`full-width@`・`phone_with_hyphen`・`postal_with_hyphen`・`space`・`surrogate_pair`・`environment-dependent_character`・`sql`・`os_command`・`html/script`）は、テンプレートの可変部分に既定の文字を入れたものである。X と組み合わせると、そこに X の種が入る（§6.1.2）。

### 6.5 NORMAL

| convModel | 値 |
|---|---|
| STRING | `test` |
| CHAR | `A` |
| NUMBER | `1` |
| DECIMAL | `1.0` |
| BOOLEAN | `true` |
| DATE | `2000-01-01` |
| DATETIME | `2000-01-01T00:00:00` |
| ENUM | referenceValues の先頭。無ければ fixedValue。どちらも無ければ失敗 |
| `-`・空 | NO_VALUE |

そのほかの convModel は、対象プロジェクトの Object の生成をランタイムに持ち込まないため失敗する。

### 6.6 コンテナ

1. 要素数を決める（§6.3.3）。NULL・EMPTY ならそこで終える。
2. COLLECTION・SET は `dataId[]`、MAP は `dataId{key}` と `dataId{value}` の子 Instruction から、要素数の分だけ子を作る。子がさらにコンテナなら、同じ規則で入れ子に作る。
3. SET の要素と MAP のキーは、構造を成り立たせるために決定論的に重複を避ける。この違いはテストの観点の多様化ではなく、技術的な要件である。

| convModel | 2番目以降の要素（番号 i）の値 |
|---|---|
| STRING | 元の値 + `_i` |
| CHAR | `A` + i の文字 |
| NUMBER・DECIMAL | 元の値 + i |
| DATE | 元の日付 + i 日 |
| DATETIME | 元の日時 + i 秒 |
| ENUM | referenceValues の i 番目（足りなければ失敗） |
| そのほか | 失敗 |

一意にする必要のある位置（SET の要素、MAP のキー）にコンテナを置く構成は対象外（失敗）とする。

### 6.7 ファイル（FILE）

#### 6.7.1 拡張子と文字コード（X）

- 拡張子の X（`file_extension` の配下）で、ファイルの接尾辞と種類を決める。主な対応は、テキスト（`.md` `.txt` `.java` `.ts` `.js` `.py` `.go` `.cpp` `.hpp` `.cs` `.c` `.h` `.rs` `.php` `.css` `.rb` `.sql` `.sh` `.ps1` `.bat` `.yml` `.yaml`）、HTML・SVG（`.html` `.htm` `.svg`）、CSV（`.csv`）、Office（`.docx` `.docm` `.doc` `.xlsx` `.xlsm` `.xls` `.pptx` `.pptm` `.ppt`）、画像（`.png` `.jpg` `.jpeg` `.gif`）、音声（`.wav` `.aiff` `.mp3` `.m4a` `.aac` `.flac`）、動画（`.mp4` `.mov` `.avi` `.webm` `.wmv`）。
- 文字コードの X（`file_encoding` の配下）で、テキストの文字コードを決める（UTF-8、UTF-8 BOM 付き、UTF-16、Shift_JIS、windows-31j）。
- X の指定が無ければ、UTF-8 の `.txt` にする。Z が `csv_*` なら `.csv`、`excel_*` なら `.xlsx` にする。

#### 6.7.2 ファイル名（Y・Z）

- 基本の名前は `testfile` + 接尾辞。
- Y の `filename_*`：`filename_null` は値全体が NULL。それ以外は、接尾辞の前の部分を変える。`filename_empty` は空、`filename_length_min`・`_min_minus_1`・`_max`・`_max_plus_1` は `a` をその文字数だけ並べたもの、`filename_length_normal_mid` は `testfile`。境界が無いときは、最小を1文字、最大を8文字として扱う。
- Z の `filename_*`：文字の構成（`abcABC`・`123456` など）、予約デバイス名（`CON`。接尾辞なし）、先頭の空白・ピリオド（半角・全角）、パスの文字列（`dir/sub/testfile`）、二重拡張子（`testfile.txt` + 接尾辞）、拡張子なし（接尾辞なし）、拡張子の大文字、Unicode の正規化の違い（NFC・NFD の `café`）を名前に反映する。

#### 6.7.3 中身（種類・Y・Z）

| 種類 | 中身 |
|---|---|
| テキスト・HTML・SVG | `mirror_test`。Z の `filedata_*` で文字の構成を変える（`abcABC`・`123456`・`!@#$%`・`Aａ1１`・`Ab12`・`Aａ1!漢`） |
| CSV | 見出し付きの2行。Z の `csv_*` で、見出しなし、区切り文字、引用符、項目内の改行・カンマ・引用符、列数の不一致、末尾の改行の有無を変える |
| Office | 見本のファイル（`src/main/resources/mirror-samples/office/`）の中身。Z の `excel_*` は、それぞれの見本の `.xlsx`（複数シート、空シート、結合セル、数式セル、日付セル、非表示シート、パスワード付き） |
| 画像 | JDK（ImageIO）で作る 1×1 の画像 |
| WAV・AIFF | 正しいヘッダだけのファイル |
| そのほかの音声・動画 | 形式のシグネチャだけの最小のファイル（再生できることは求めない） |

- Z の `file_extension_spoofing` は拡張子と違うテキストの中身、`file_corrupted_data` は先頭4バイトの後ろを壊した中身、`file_interrupted_data` は中身を半分で切ったものにする。
- Y の `filevolume_*` は、テキスト・CSV・そのほかの音声・動画の中身のバイト数を変える（`filevolume_empty` は0、`_min`・`_min_minus_1`・`_max`・`_max_plus_1` は境界のバイト数。境界が無いときは最小を1、最大を1024として扱う）。画像・WAV・AIFF・Office の中身は変えない。
- Office の見本は、Word・Excel・PowerPoint で1度作り、文書情報を消したもの。マクロ版はマクロ対応の形式で保存しただけで、マクロは入っていない。ランタイムは中身をコピーするだけで、Office のライブラリは使わない。

#### 6.7.4 安全弁

対象は Z の `file_security_zip_bomb`・`file_security_pixel_bomb`・`file_security_embedded_eicar_test_string`・`file_security_file_with_macros`・`file_security_multiple_chaotic_mix` の5つ。

```text
ロックファイル（testDataFileLock）がある → 作らない（BLOCKED。理由に「locked」）
許可ファイル（testDataFileAllow）がある → 作る
どちらも無い                          → 作らない（BLOCKED。理由に「not permitted」）
```

既定では何も作らない。作ることが許可された場合も、今は無害な代わりのテキストを書くだけである（§17）。

#### 6.7.5 書き出しと型

- ファイルは `fileDir` の下に `f{連番}{接尾辞}` の名前で書き出し、JVM の終了時に消す。`fileDir` は、指定があればそれ、無ければ Evidence の出力先と同じフォルダの `generated-files`、それも無ければ一時フォルダの `mirror-generated-files`。
- 要求された型に合わせて返す：`java.io.File`・`java.nio.file.Path` は書き出したファイル、Spring の `MultipartFile` は `MockMultipartFile`（リフレクションで作る。spring-test がクラスパスに要る。元のファイル名は論理的なファイル名）、`Object` は `File`。そのほかの型は UNREPRESENTABLE（`NOT_CONVERTIBLE`）。

---

## 7. Java の型への変換（materialize）

### 7.1 scalar

| 要求された型 | 変換 |
|---|---|
| `String`・`Object`・`CharSequence` | そのまま |
| `char`・`Character` | ちょうど1文字（UTF-16 の1単位）。そうでなければ UNREPRESENTABLE（`CHAR_LENGTH`） |
| `byte` `short` `int` `long` `float` `double` とラッパー、`BigInteger`・`BigDecimal` | 数値として解析 |
| `boolean`・`Boolean` | `true`・`false`（大文字小文字は区別しない）だけ |
| `LocalDate`・`java.sql.Date` | 日付 |
| `LocalDateTime` | 日時（オフセット付きは受け付けない） |
| `OffsetDateTime`・`ZonedDateTime`・`Instant`・`java.util.Date`・`java.sql.Timestamp` | オフセットの無い値は UTC として解釈する |
| `LocalTime`・`OffsetTime`・`java.sql.Time` | 日時の値なら時刻の部分を使う |
| `UUID` | UUID として解析 |
| enum | 列挙子の名前で解決 |

- 値が NULL・NO_VALUE のとき、参照型には null を返し、プリミティブ型は UNREPRESENTABLE（`NULL_TO_PRIMITIVE`）。
- 解析できない値は UNREPRESENTABLE（`NOT_CONVERTIBLE`）。
- 対象プロジェクト固有のクラスへの変換は、呼び出し側の誤りとして失敗する（`IllegalStateException`）。

### 7.2 コンテナ

| convModel・referenceType | Java の実装 |
|---|---|
| COLLECTION + `T[]` | Java の配列（要素の型は `T`。プリミティブの配列に null は入れられない → `NULL_TO_PRIMITIVE`） |
| COLLECTION + `LinkedList` / `Vector` / `Stack` | それぞれのクラス |
| COLLECTION + `Queue` / `Deque` / `ArrayDeque` | `ArrayDeque`（null は入れられない → `NULL_IN_CONTAINER`） |
| COLLECTION + そのほか（`List` など） | `ArrayList` |
| SET + `TreeSet` / `SortedSet` / `NavigableSet` | `TreeSet`（null は入れられない） |
| SET + そのほか | `LinkedHashSet` |
| MAP + `TreeMap` / `SortedMap` / `NavigableMap` | `TreeMap`（null のキーは入れられない） |
| MAP + `ConcurrentHashMap` / `ConcurrentMap` | `ConcurrentHashMap`（null のキー・値は入れられない） |
| MAP + そのほか | `LinkedHashMap` |

- 要素の型は、子 Instruction の referenceType で決める。
- 子が1つでも UNREPRESENTABLE なら、コンテナ全体が UNREPRESENTABLE になる。
- 作ったコンテナが要求された型に代入できないときは、呼び出し側の誤りとして失敗する。

---

## 8. UNREPRESENTABLE の理由

UNREPRESENTABLE は、型や言語の性質で値を作れない・渡せないことを表す。ランタイムの欠陥ではない。

| 理由 | 意味 |
|---|---|
| `BOUNDARY_UNDEFINED` | 境界の ID が指定されたが、境界（validationMin・validationMax）が定義されていない |
| `NEGATIVE_SIZE` | 長さ・要素数が負になる |
| `NULL_TO_PRIMITIVE` | null をプリミティブ型で渡せない |
| `NOT_CONVERTIBLE` | 生成した値を要求された型に変換できない |
| `CHAR_LENGTH` | char に1文字（UTF-16 の1単位）を超える値は入らない |
| `NULL_IN_CONTAINER` | 要求されたコンテナの型が null の要素・キー・値を受け付けない |

未知の Mirror ID、定義の無い組み合わせ、欠けた Instruction や Replay データは欠陥なので、UNREPRESENTABLE にせず例外で止める（§13）。

---

## 9. Evidence

Evidence は Replay 用の控えではなく、**実行時に実際に投入したテストデータの証跡**である。生成した値は、コンテナの根だけでなく構成要素も記録する。Evidence に残らない値を実行時に作ってはならない。

### 9.1 列

```text
CaseNo,dataId,targetId,dataRole,convModel,mirrorX,mirrorY,mirrorZ,validationMin,validationMax,validationMinInclusive,validationMaxInclusive,validationFraction,nullable,referenceType,elementIndex,valueState,actualValue,actualLength,runMode,reason
```

| 列 | 説明 |
|---|---|
| Instruction の列 | 値の元になった Instruction（`fixedValue`・`referenceValues` を除く） |
| `elementIndex` | 同じ `CaseNo + dataId` から複数の実体ができるときの発生順の番号（下記） |
| `valueState` | `NULL` `EMPTY` `VALUE` `NO_VALUE` `UNREPRESENTABLE` `BLOCKED` |
| `actualValue` | 実際に使った値（文字列）。コンテナの行は空。FILE は書き出したファイルのパス |
| `actualLength` | 文字列は Unicode のコードポイント数、コンテナは実際の要素数。NULL・NO_VALUE・UNREPRESENTABLE は `-1` |
| `runMode` | `GENERATE` または `REPLAY` |
| `reason` | UNREPRESENTABLE のときは `理由: 詳細`、BLOCKED のときは詳細。それ以外は空 |

### 9.2 elementIndex

```text
-1      … scalar の直接の値 / コンテナの根 / 番号が当てはまらない行
0..N    … Collection・配列・Set の要素、Map のキーと値、親の要素として作られた入れ子のコンテナ
```

- 0から始まり、決定論的な深さ優先の生成順で振る。
- Map の `{key}` と `{value}` は別の dataId だが、同じエントリには同じ番号を振る。
- 入れ子のコンテナは、自分の行にも親から見た番号を振り、その行の `actualLength` に自分の要素数を記録する。

### 9.3 記録の規則

- 記録は `getValue` の1回目だけ行う（2回目以降は記録しない）。
- 出力先が無い・空ならヘッダを書き、あれば追記する。実行ごとに新しい Evidence が要るときは、呼び出し側が開始前に出力先を切り替える。
- 追記は同期化している（同じ JVM の中での競合を防ぐ）。
- 値・状態・長さで NULL と空文字を必ず区別する。

---

## 10. Replay

Replay は、Evidence に記録した**実際の実行値をそのまま再構築する**機能である。

1. 構築時に Evidence CSV 全体を読み込む（必要な列が無い、キー `CaseNo + dataId + elementIndex` が重複する、数値・列挙の値が不正な場合は失敗）。
2. scalar・コンテナの根・各要素について、キーが完全に一致する行を探す。無ければ即時に失敗し、GENERATE には切り替えない。
3. `valueState`・`actualValue`・`actualLength` から値を復元する。Mirror の生成器は呼ばない。
4. コンテナの VALUE の行は `actualLength >= 0` が必須。コンテナの NO_VALUE は不可。
5. UNREPRESENTABLE・BLOCKED の行は、`reason` から状態と理由を復元する（UNREPRESENTABLE で理由が読めなければ失敗）。
6. FILE は、記録したパスのファイルを読む。ファイルが無ければ失敗する。
7. Replay のときも、Evidence の出力先があれば、実際に Replay した値を新しく記録する。

---

## 11. 再現性

GENERATE は、同じ Instruction と同じライブラリの版なら同じ値を返す。

- 乱数を使わない。
- 現在の日時を使わない。
- 既定のロケール・タイムゾーンに依存しない（オフセットの無い日時は UTC として解釈する）。
- 要素数、Set・Map の重複の避け方、要素を作る順序、ファイルの中身も決定論的に決める。

---

## 12. モック（StrictMocks）

- `StrictMocks.mock(Class)` は、既定の応答を `StrictAnswer` にした Mockito のモックを作る。応答を指定していない呼び出しは `UnstubbedCallError` を投げる。`toString()`・`hashCode()`・`equals(Object)` だけは Mockito の既定の応答のままにする。
- 応答は `doReturn(x).when(mock).method(args)`・`doThrow`・`doAnswer`・`doNothing` で指定する。`when(mock.method(args)).thenReturn(x)` は、括弧の中の呼び出しが既定の応答に届いて `UnstubbedCallError` になるため使えない。
- 戻り値の無いメソッドも `doNothing()` で指定する。引数が指定と違う呼び出しは、指定していない呼び出しとして止まる。
- `verify(mock).method(args)` はそのまま使える。final クラスもモックにできる。
- `UnstubbedCallError` は `Error` を直接継承する。SUT の `catch (Exception e)` に握りつぶされず、`AssertionError` でもないため、JUnit は判定の失敗ではなくテストの準備の誤り（エラー）として報告する。
- 指定していない呼び出しは Evidence に記録しない（Evidence はランタイムが作った値の記録で、モックの呼び出しは対象ではない）。

---

## 13. エラー処理

本ライブラリは独立したプロセスではないため、終了コードは扱わない。契約違反（欠陥）は主に `IllegalStateException`・`IllegalArgumentException` として呼び出し元の JUnit へ伝わり、テストを失敗させる。型や言語の性質で値を作れない・渡せないことは、例外にせず状態で返す。

| 種類 | 扱い |
|---|---|
| Instruction・Replay CSV の読み込みの失敗、CSV が空、必要な列が無い | 例外 |
| Instruction・Replay のキーの重複 | 例外 |
| 必須のシステムプロパティが無い、REPLAY の入力が無い | 例外（構築時） |
| Instruction が見つからない（子 Instruction を含む） | 例外 |
| コンテナでない行への `getContainerSize`、`getContainerSize` の後の同じキーへの `getValue` | 例外 |
| Replay のデータ・ファイルが無い | 例外（GENERATE に切り替えない） |
| 未知の Mirror ID、定義の無い軸の組み合わせ、コンテナの根への X・Z | 例外 |
| `within_definition`・ENUM の NORMAL・ENUM の一意化で referenceValues が足りない | 例外 |
| SET の要素・Map のキーの衝突、一意にする位置のコンテナ | 例外 |
| 対象プロジェクト固有のクラスへの変換、要求された型にコンテナを代入できない | 例外 |
| Evidence の初期化・追記の失敗、ファイルの書き出しの失敗 | 例外 |
| 境界が無い、長さ・要素数が負、型に合わない値、プリミティブへの null、null を受け付けないコンテナ、FILE を渡せない型 | UNREPRESENTABLE（§8） |
| 安全弁で作らなかった危険なファイル | BLOCKED |
| 応答を指定していないモックの呼び出し | `UnstubbedCallError` |

---

## 14. ビルド・依存関係

| 種類 | 名称 | 版 | スコープ | 用途 |
|---|---|---|---|---|
| JDK | Java | 17 | — | コンパイル（source・target 17） |
| 依存 | `org.junit.jupiter:junit-jupiter` | 5.10.2 | compile | 対象プロジェクトが JUnit 5 を本ライブラリから受け取る。本ライブラリの単体テストにも使う |
| 依存 | `org.mockito:mockito-core` | 5.23.0 | compile | `StrictMocks` |
| Maven Plugin | `maven-surefire-plugin` | 3.3.1 | — | JUnit 5 の実行 |

- 対象プロジェクトは本ライブラリを test スコープで1つ足せば、JUnit 5 と Mockito を受け取れる。対象が同じ依存を持つ場合は、Maven の規則により対象の版が優先される。
- POI などの Office のライブラリは使わない（Office は見本のファイルを使う）。
- Spring の `MultipartFile` を使う場合は、対象プロジェクト側に spring-test が必要（本ライブラリは依存しない）。

---

## 15. 自動テスト

| テストクラス | 主な確認内容 |
|---|---|
| `TestDataRuntimeTest` | Y の最大 + 1 の生成と Evidence の記録、NULL と EMPTY の区別、文字列の境界の長さ、生成器を使わない Replay、Replay の欠けで即時失敗、UNREPRESENTABLE の Replay、X の種の決定性、対象プロジェクトのクラスへの変換の拒否、2回目の取得で同じ値を返し Evidence を追記しないこと、型が受け付けない値・プリミティブへの null・境界なし・負の長さ・2文字以上の char が UNREPRESENTABLE になること、含まない境界で最も近い値を使うこと |
| `ContainerRuntimeTest` | NORMAL の List が3要素で Evidence に記録されること、空の List、NULL の List、配列と子 Instruction、Map の3エントリとキーの一意化、Set の要素の一意化、referenceType に応じた実装クラス、null を受け付けないコンテナと境界の無い要素数が UNREPRESENTABLE になること、UNREPRESENTABLE の子でコンテナ全体が UNREPRESENTABLE になること、2回目の取得で同じ値の新しいコンテナを返すこと、コンテナと子の Replay、`getContainerSize` が子 Instruction なしで要素数・EMPTY・NULL を返すこと、Evidence にコンテナの行だけを記録すること、`getContainerSize` の後の `getValue` が欠陥になること |
| `FileRuntimeTest` | FILE を書き出して `File`・`Path` で返すこと、`filename_null` で NULL になること、危険なファイルが既定で BLOCKED になること、BLOCKED の記録と Replay、記録したパスからの Replay |
| `converter/RuntimeValueConverterTest` | オフセットの無い日時が UTC になること、時刻の型が時刻の部分を使うこと、日付の型、`LocalDateTime` がオフセット付きを受け付けないこと、boolean が厳密であること、char が1単位であること、空文字が数値にならないこと、プリミティブへの null、対象プロジェクトのクラスが欠陥として扱われること |
| `file/FileValueGeneratorTest` | 既定が UTF-8 のテキストであること、拡張子と種類、文字コード、Office が見本から作られること、ファイル名と容量、危険な Z が既定で止まること・許可されれば作られること、カタログのファイル系の全 ID が作られるか安全弁で止まること |
| `generator/MirrorCatalogCoverageTest` | `Docs/10_DataMaster` のカタログを読み、X の全 ID に種があること、Y・Z の全 ID が生成されること、`z_x_element.csv` の X + Z の組と Y あり の Z がすべて定義されていること（ファイル系は別に確認） |
| `generator/MirrorValueResolverTest` | X だけの値が文字列の境界に収まること、`hw_hiragana` が半角カタカナの種を使うこと、X + Y（文字列・数値の表記）、桁数（整数・小数）、X + Z、Y + Z、定義の無い組み合わせが欠陥になること |
| `generator/MirrorYValueGeneratorTest` | 長さの7つの ID、数値の境界、含まない小数の境界の刻み、境界なしで UNREPRESENTABLE、未知の ID が欠陥になること |
| `mock/StrictMocksTest` | 指定していない呼び出しで止まること、`catch (Exception e)` に握りつぶされないこと、`do〜` で応答を指定できること、引数が違えば止まること、戻り値の無いメソッドも止まること、`toString`・`equals`・`hashCode` は止まらないこと、`verify` が使えること、`when(...)` の書き方は止まること、final クラスもモックにできること |

---

## 16. 利用例（生成 JUnit の側）

```java
// fixture：テストクラスで1回だけ作る
static TestDataRuntime testData;

@BeforeAll
static void setUp() {
    testData = TestDataRuntime.fromSystemProperties();
}

@AfterAll
static void tearDown() {
    testData.close();
}

@Test
@DisplayName("TEMP_0000-0001-0001-0003_00")
void case0003() {
    // 値は判定より前に取得し、状態を確かめる
    TestValue<String> name = testData.getValue(CASE_NO, "request.dbName", String.class);
    assumeTrue(name.isUsable(), () -> name.state() + ": " + name.detail());

    // DTO は生成 JUnit が組み立てる（ランタイムは組み立てない）
    ConnectionSettingRequest request = new ConnectionSettingRequest();
    request.setDbName(name.value());

    // 依存先のモックは StrictMocks で作り、応答は do〜 で指定する
    ConnectionRepository repository = StrictMocks.mock(ConnectionRepository.class);
    doReturn(Optional.empty()).when(repository).findByName(name.value());

    // 判定
    assertThrows(IllegalArgumentException.class, () -> wrapper.create(request));
}
```

コンテナ・ファイルも同じ `getValue` から取得する。

```java
TestValue<List> items = testData.getValue(caseNo, "items", List.class);
TestValue<Map> mapping = testData.getValue(caseNo, "mapping", Map.class);
TestValue<String[]> args = testData.getValue(caseNo, "args", String[].class);
TestValue<Path> upload = testData.getValue(caseNo, "file", Path.class);
```

要素の型をランタイムで作れないコンテナ（`test_data_container_no_child.csv` に載ったもの）は、要素数だけを取得し、要素は生成 JUnit が作る。

```java
TestValue<Integer> size = testData.getContainerSize(caseNo, "a1");
assumeTrue(size.isUsable(), () -> size.state() + ": " + size.detail());
Annotation[] a1 = null;
if (size.state() != TestValue.State.NULL) {
    a1 = new Annotation[size.value()];
    for (int i = 0; i < a1.length; i++) {
        a1[i] = StrictMocks.mock(Annotation.class, "a1[" + i + "]");
    }
}
```

---

## 17. 今後の課題

- 危険なファイル（Zip 爆弾など）は、許可されても今は無害な代わりのテキストを書くだけである。実際の中身を作るかどうかと、そのための十分な安全対策（隔離した環境など）は今後の課題。
- `mirror_x_axis.csv` の `hw_hiragana`（半角ひらがな）はカタログの誤りであり、カタログを直すまで半角カタカナの種を使う。
- 他の言語（Pytest・Go・C#・TypeScript など）のランタイムは、共通の `convModel` と Instruction の契約に合わせて作る。Java のランタイムの型の判定をそのまま共通化することは目的としない。
