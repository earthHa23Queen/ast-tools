# junit-common-library

`ast-tools-dev` の JUnit 実行時共通ライブラリ（Java 17）。

テストデータ指示 CSV（Instruction CSV）を JUnit の実行時に読み込み、鏡の原理の Mirror X / Y / Z または NORMAL 規則から Java の値を決定論的に生成します。生成した値は Evidence CSV に記録し、REPLAY で同じ値を再現できます。依存先のモックを作る `StrictMocks` も持ちます。

詳細は [ツール詳細設計書](../../Docs/04_ToolDesign/Java/ツール詳細設計書_java_test_library.md) を参照してください。

## 役割

```text
Instruction CSV
        ↓
TestDataRuntime
        ├─ GENERATE: Mirror ID / NORMAL → Java の値
        └─ REPLAY:   Evidence の実測値 → Java の値
        ↓                       ↓
Generated JUnit             Evidence CSV
        ↓
SUT
```

ランタイムが扱うもの：

```text
scalar / value
Collection / Java 配列 / Set / Map（入れ子を含む）
FILE（File / Path / MultipartFile）
Evidence / Replay
StrictMocks（応答を指定していない呼び出しで止まるモック）
```

ランタイムが扱わないもの（Generated JUnit の責務）：

```text
対象プロジェクトの DTO / Object の組み立て（constructor / setter / builder / factory）
SUT の呼び出し
assertion / オラクル
テストのスキップの判断
「要素1は正常、要素2は異常」のようなシナリオ固有の要素の並べ方
```

## 使い方

```java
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
void example() {
    TestValue<String> dbName = testData.getValue(caseNo, "request.dbName", String.class);
    assumeTrue(dbName.isUsable(), () -> dbName.state() + ": " + dbName.detail());

    ConnectionSettingRequest request = new ConnectionSettingRequest();
    request.setDbName(dbName.value());
    ...
}
```

Collection / 配列 / Map / FILE も同じ `getValue` から取得します。

```java
TestValue<List> items = testData.getValue(caseNo, "items", List.class);
TestValue<Map> mapping = testData.getValue(caseNo, "mapping", Map.class);
TestValue<String[]> args = testData.getValue(caseNo, "args", String[].class);
TestValue<Path> file = testData.getValue(caseNo, "file", Path.class);
```

要素の型をランタイムで作れないコンテナ（要素が DTO・インターフェース・型変数などで、子の Instruction が無いもの）は、`getContainerSize` で要素数だけを取得し、要素は Generated JUnit が作ります。同じコンテナに `getValue` は使えません。

```java
TestValue<Integer> size = testData.getContainerSize(caseNo, "a1");   // VALUE: 要素数 / EMPTY: 0 / NULL: コンテナが null
```

### 戻り値の状態（`TestValue<T>`）

| 状態 | 意味 | `isUsable()` |
|---|---|---|
| `VALUE` | 値あり | true |
| `NULL` | null を意図して渡す | true |
| `EMPTY` | 空文字・空のコンテナ | true |
| `UNREPRESENTABLE` | 要求された Java 型で値を作れない・渡せない（`reason()` で理由） | false |
| `BLOCKED` | 危険なファイルを、許可されていないため作らなかった | false |

- 値は判定（`assertThrows` など）の前に取得し、`isUsable()` が false ならスキップ（JUnit の Assumptions）してください。スキップするかはランタイムではなく Generated JUnit が決めます。
- `isUsable()` が false のときに `value()` を呼ぶと例外になります。
- 同じ `CaseNo + dataId` の2回目の取得は、1回目と同じ値を返します（Evidence は追記しません）。

## Instruction CSV

```text
CaseNo,dataId,targetId,dataRole,convModel,mirrorX,mirrorY,mirrorZ,validationMin,validationMax,validationMinInclusive,validationMaxInclusive,validationFraction,nullable,referenceType,fixedValue,referenceValues
```

- `CaseNo + dataId` が一意のキー。
- `convModel` は多言語共通の独自の正規化モデル（`STRING` `CHAR` `NUMBER` `DECIMAL` `BOOLEAN` `DATE` `DATETIME` `ENUM` `COLLECTION` `SET` `MAP` `FILE`）。Java の具体型は `convModel + referenceType` で決めます。
- Collection / 配列 / Set の子は `dataId[]`、Map の子は `dataId{key}` / `dataId{value}`。
- コンテナの Mirror Y（`array_length_*`）は要素数を表します。指定なしは原則3要素。
- `validationMinInclusive` / `validationMaxInclusive` は `1` = 含む、`0` = 含まない、`-` = 指定なし。`validationFraction` は DECIMAL の小数部の桁数。
- 未知の Mirror ID・定義の無い軸の組み合わせは、推測せず例外で止まります。

## Evidence CSV

```text
CaseNo,dataId,targetId,dataRole,convModel,mirrorX,mirrorY,mirrorZ,validationMin,validationMax,validationMinInclusive,validationMaxInclusive,validationFraction,nullable,referenceType,elementIndex,valueState,actualValue,actualLength,runMode,reason
```

- Evidence / Replay のキーは `CaseNo + dataId + elementIndex`。`elementIndex=-1` は直接の値・コンテナの根、`0..N` は要素・Map のキーと値。
- コンテナの行は `actualLength` に要素数を記録し、`actualValue` は空。FILE の `actualValue` は書き出したファイルのパス。
- `reason` は UNREPRESENTABLE・BLOCKED の理由。
- Evidence は Replay 用だけでなく、実際に投入した値の実行証跡です。

## 実行モードとシステムプロパティ

| プロパティ | 必須 | 説明 |
|---|---|---|
| `testDataFile` | 必須 | Instruction CSV |
| `testDataEvidenceFile` | 任意 | Evidence の出力先 |
| `testDataReplayFile` | REPLAY のとき必須 | Replay の入力 CSV |
| `testDataMode` | 任意 | `generate`（既定）/ `replay` |
| `testDataFileDir` | 任意 | FILE の書き出し先 |
| `testDataFileLock` | 任意 | 安全弁のロックファイル（あれば危険なファイルを作らない） |
| `testDataFileAllow` | 任意 | 安全弁の許可ファイル（あれば危険なファイルを作る） |

- GENERATE：Mirror ID と NORMAL 規則から決定論的に生成し、Evidence に記録します。
- REPLAY：Evidence の `valueState / actualValue / actualLength / elementIndex` から復元します。生成器への切り替えはせず、データが欠けていれば即時に失敗します。
- 危険なファイル（Zip 爆弾・ピクセル爆弾・EICAR・マクロ付き・それらの混在）は、ロックファイルも許可ファイルも無ければ作らず、`BLOCKED` を返します。

## StrictMocks

```java
ConnectionRepository repository = StrictMocks.mock(ConnectionRepository.class);
doReturn(Optional.empty()).when(repository).findByName("db1");
doNothing().when(repository).delete("db1");
...
verify(repository).findByName("db1");
```

- 応答を指定していない呼び出しは `UnstubbedCallError`（`Error` の系統。`catch (Exception e)` に捕まりません）を投げます。
- 応答は `doReturn` / `doThrow` / `doAnswer` / `doNothing` で指定します。`when(mock.method()).thenReturn(x)` は使えません（括弧の中の呼び出しが止まるため）。
- 戻り値の無いメソッドも `doNothing()` で指定します。引数が指定と違う呼び出しも止まります。

## ビルドと利用

```bash
mvn test
mvn install
```

対象プロジェクトでは、テスト用の依存として次を1つ追加します。JUnit Jupiter（5.10.2）と Mockito（5.23.0）は、このライブラリの依存として入ります。

```xml
<dependency>
    <groupId>com.ast_tool</groupId>
    <artifactId>junit-common-library</artifactId>
    <version>0.1.0</version>
    <scope>test</scope>
</dependency>
```

Spring の `MultipartFile` で FILE を受け取る場合は、対象プロジェクト側に spring-test が必要です。
