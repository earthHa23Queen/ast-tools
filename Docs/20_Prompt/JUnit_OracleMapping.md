# 判定の書き方（JUnit）

この文書は、テスト仕様書の判定1件（観測対象 × 関係）を、JUnit 5 と Mockito の判定のコードにする方法を定めます。
どの判定を書くか（判定の中身）は、テスト仕様書と、点検（`Oracle_Inspection.md`）で決まります。この文書は、決まった判定をどう書くかだけを扱います。

---

# 1. 位置づけ

- 判定は、テスト仕様書の3列の同じ番号 n の行（Observation・Expected・FailureDiscrimination）です。
- 観測の位置（どの値・どの経路・どの依存先か）と比較の相手は、自然言語の列（確認内容・想定結果・想定結果判断基準・判断手順）の同じ番号の文から読み取ります。
- コードの構造（Wrapper・Scenario・fixture）は `JUnitDesignYAML.md` に、値の取得とモックの作り方は `ツール詳細設計書_java_test_library.md` に従います。

---

# 2. 共通の決まり

## 2.1 値の取得は判定の外で行う

テストデータは、SUT の呼び出しと判定より前に、すべて `TestDataRuntime.getValue` で取得します。
`isUsable()` が false なら、判定の前にスキップします（`Assumptions.assumeTrue`）。
`getValue` を `assertThrows` などの中で呼んではいけません（取得の失敗が、判定の結果に混ざるため）。

## 2.2 1つの判定を、1つ以上の assertion・verify にする

- テスト仕様書の判定は、すべてコードにします。省いてはいけません。
- 1つの判定に、複数の assertion が要ることがあります（例：コンテナの件数と要素）。
- assertion の失敗メッセージには、判定の番号を含めます（例：`"判定2: return_value equals"`）。どの判定で FAIL したかを、テスト結果から分かるようにするためです。メッセージを渡せない `verify` には、直前に同じ内容のコメントを書きます。

## 2.3 FailureDiscrimination が失敗の条件になるように書く

FailureDiscrimination は、FAIL とすべき状態（Expected の反対）です。
書いた assertion が、FailureDiscrimination の状態のときに必ず失敗し、Expected の状態のときに必ず成功することを確かめてください。

## 2.4 SUT の呼び出しは1回にする

1つのケースで SUT を呼ぶのは、原則1回です。
例外の判定と、戻り値・状態の判定を同じケースで書くときは、例外を `assertThrows`・`assertDoesNotThrow` で受けて、その結果（戻り値）を後の判定に使います。

```java
String actual = assertDoesNotThrow(() -> wrapper.append(str.value(), suffix.value()), "判定1: exception not_occurs");
assertEquals(str.value() + suffix.value(), actual, "判定2: return_value equals");
```

2回目の実行が要るのは、実行どうしの関係（第3.13節）だけです。

---

# 3. 観測対象ごとの書き方

単体テストで使う観測対象（`oracle_vocabulary.csv` の `unit_test_use` が `USE`）ごとに、使える関係と書き方を示します。
関係は `oracle_observation_relation.csv` に許されたものだけです。

## 3.1 `exception`（例外）

| 関係 | 書き方 |
|---|---|
| `occurs` | `assertThrows(Throwable.class, () -> 呼び出し)`。例外クラスまでは問わない |
| `not_occurs` | `assertDoesNotThrow(() -> 呼び出し)` |
| `occurs_class` | `assertThrows(例外クラス.class, () -> 呼び出し)` |
| `not_occurs_class` | 呼び出しを `try` で囲み、指定の例外クラスが投げられたら `fail(...)`。指定以外の例外が投げられた場合も FAIL になる書き方にする |

- 例外クラスは、根拠（ドキュメントコメントの `@throws`、プロジェクト情報）に書かれたものだけを使います。根拠が無ければ `occurs` の粒度にします。
- `UnstubbedCallError`（応答を指定していないモックの呼び出し）は、判定の対象の例外ではありません。`assertThrows(Throwable.class, …)` は `Error` も受けてしまうので、`occurs` は次のように書きます。

```java
Throwable thrown = assertThrows(Throwable.class, () -> wrapper.parse(text.value()), "判定1: exception occurs");
assertFalse(thrown instanceof UnstubbedCallError, "判定1: モックの応答の指定漏れ（テストの準備の誤り）");
```

## 3.2 `input_rejection`（入力拒否）

関係は `exception` と同じ（`occurs`・`not_occurs`・`occurs_class`・`not_occurs_class`）です。

- 拒否の観測の方法は、SUT の振る舞いで決まります：例外を投げる、エラーを表す戻り値を返す、検証の結果を返す。ドキュメントコメントとプロジェクト情報から、どの方法で拒否するかを判断し、その方法で観測します。
- 例外で拒否する場合は、第3.1節と同じ書き方にします。
- エラーを表す戻り値で拒否する場合は、その戻り値を判定します（例：`assertFalse(result)`、エラーの状態を表すフィールドを確かめる）。
- `occurs` で、例外が投げられたことだけを確かめるときも、その例外が入力の拒否であって、テストの準備の誤り（`UnstubbedCallError`、DTO の組み立ての失敗など）でないことを確かめてください。

## 3.3 `return_value`（戻り値の値）

| 関係 | 書き方 |
|---|---|
| `equals` / `not_equals` | `assertEquals(期待, actual)` / `assertNotEquals(期待, actual)`。配列は `assertArrayEquals`。浮動小数は許容誤差付きの `assertEquals(期待, actual, 誤差)` |
| `same` / `not_same` | `assertSame` / `assertNotSame` |
| `contains` / `not_contains` | 文字列は `assertTrue(actual.contains(相手))` / `assertFalse(...)` |
| `starts_with` / `not_starts_with` | `assertTrue(actual.startsWith(相手))` / `assertFalse(...)` |
| `ends_with` / `not_ends_with` | `assertTrue(actual.endsWith(相手))` / `assertFalse(...)` |
| `is_null` / `is_not_null` | `assertNull` / `assertNotNull` |
| `is_empty` / `is_not_empty` | 文字列・コンテナの `isEmpty()` を `assertTrue` / `assertFalse` |
| `in_range` / `not_in_range` | 下限・上限との比較を `assertTrue` / `assertFalse`（含む・含まないは根拠どおり） |
| `reached` / `not_reached` | 入力の値が戻り値に残る（含まれる・一致する）ことを確かめる。どちらの関係で確かめるかは、自然言語の列に従う |
| `not_substituted` / `substituted` | 入力の値が、別の値に置き換えられずに残ることを確かめる |

## 3.4 `return_field`・`return_path`（戻り値のフィールド・入れ子の経路）

関係と書き方は `return_value` と同じです。比べる値は、戻り値から getter（または公開されたフィールド）でたどった値です。

```java
assertEquals(name.value(), actual.getName(), "判定2: return_field equals");
assertEquals(city.value(), actual.getAddress().getCity(), "判定3: return_path equals");
```

経路の途中が null になりうるときは、途中の null の判定を先に書きます。getter が無い経路は、Cleaner の表で確かめてから使います。

## 3.5 `return_container`（戻り値のコンテナ）

| 関係 | 書き方 |
|---|---|
| `size_equals` / `not_size_equals` | `assertEquals(期待の件数, actual.size())` / `assertNotEquals(...)`。配列は `length` |
| `is_empty` / `is_not_empty` | `assertTrue(actual.isEmpty())` / `assertFalse(...)` |
| `contains` / `not_contains` | `assertTrue(actual.contains(要素))` / `assertFalse(...)`。Map はキーなら `containsKey`、値なら `containsValue` |
| `equals` / `not_equals` | コンテナ全体の比較。順序に意味がある（List・配列）ときだけ順序込みで比べる。Set・Map は順序を比べない |
| `is_null` / `is_not_null` | `assertNull` / `assertNotNull` |
| `reached` / `not_reached`・`not_substituted` / `substituted` | 入力の要素が戻り値のコンテナに残ることを確かめる |

テスト仕様書に無い順序や一意性を、判定に足してはいけません。

## 3.6 `response`（レスポンス）

関係は `return_value` と同じです。status は `in_range` / `equals` で、body は経路をたどって判定します。

```java
assertEquals(200, response.getStatusCode().value(), "判定1: response equals");
```

## 3.7 `return_type_property`（戻り値の型の性質）

`equals` / `not_equals` で、戻り値の型（`actual.getClass()` や `assertInstanceOf`）を確かめます。
この判定だけでケースを終えてはいけません。必ず他の判定と組み合わせます。

## 3.8 `dependency_invocation`（依存先の呼び出し）

依存先のモックに対して、Mockito の `verify` で書きます。

| 関係 | 書き方 |
|---|---|
| `invoked_exactly`（回数 n） | `verify(mock, times(n)).method(引数)`。呼ばれないことは `times(0)`（`never()`） |
| `not_invoked_exactly` | 呼び出しの回数を数え、n でないことを確かめる。`mockingDetails(mock).getInvocations()` で、対象のメソッドの回数を数えて `assertNotEquals(n, 回数)` |
| `invoked_at_least`（回数 n） | `verify(mock, atLeast(n)).method(引数)` |
| `not_invoked_at_least` | 回数を数えて `assertTrue(回数 < n)` |
| `invoked_in_order` | `InOrder inOrder = inOrder(mock1, mock2); inOrder.verify(mock1).a(); inOrder.verify(mock2).b();` |
| `not_invoked_in_order` | 呼び出しの記録（`mockingDetails(...).getInvocations()`）から順番を取り出し、決められた順番でないことを確かめる |

- 引数を問わないときは `any()` などの引数の一致条件を使います。
- 判定するのは、ケースの判定にある依存先とメソッドだけです。分からないからといって、すべての依存先を `verify` してはいけません。
- モックに自分でメソッドを呼び、その呼び出しを `verify` することは判定になりません（SUT の振る舞いを観測していない）。

## 3.9 `dependency_argument`（依存先への引数）

依存先に渡された引数を `ArgumentCaptor` で取り出し、`return_value` と同じ関係で判定します。

```java
ArgumentCaptor<Connection> captor = ArgumentCaptor.forClass(Connection.class);
verify(repository).save(captor.capture());
assertEquals(name.value(), captor.getValue().getName(), "判定3: dependency_argument equals");
```

## 3.10 `state_change`（状態変化）

SUT 自身または引数の状態を、実行の前と後で比べます。

| 関係 | 書き方 |
|---|---|
| `changed` / `unchanged` | 実行前の値を控え、実行後の値と比べる（`assertNotEquals` / `assertEquals`） |
| `equals` / `not_equals` | 実行後の状態を、比較の相手と比べる |
| `is_null` / `is_not_null` | 実行後の状態が null か |

状態は、Wrapper から取り出した SUT（例：`wrapper.sut()`）の getter など、Cleaner の表で確かめた読み出しの手段で観測します。

## 3.11 `input_unchanged`（入力の不変）

| 関係 | 書き方 |
|---|---|
| `unchanged` / `changed` | 実行前に入力の写し（コピー）を作り、実行後の入力と比べる |

- 写しは、元の値を変えても写しが変わらない形で作ります。String や数値などの不変の値はそのまま、List は `new ArrayList<>(list)`、配列は `clone()`、Map は `new LinkedHashMap<>(map)`。
- DTO は、比べるフィールドの値を個別に控えます（`equals` が定義されているとは限らないため）。

## 3.12 `instance_creation`（インスタンス生成・初期状態）

コンストラクタ（または生成のメソッド）の結果と、その初期状態を判定します。関係は `is_null` / `is_not_null`、`equals` / `not_equals`、`is_empty` / `is_not_empty` です。
初期状態は、getter などの読み出しの手段で観測します。

## 3.13 `execution_relation`（実行どうしの関係）

2回目の実行が要る観測対象です。

| 関係 | 書き方 |
|---|---|
| `deterministic` / `not_deterministic` | 同じ入力で2回実行し、結果が同じ（違う）ことを確かめる |
| `idempotent` / `not_idempotent` | 結果を同じメソッドにもう一度渡し、結果が変わらない（変わる）ことを確かめる |
| `round_trip` / `not_round_trip` | 逆の操作のメソッド（Cleaner の表で、同じクラスにあることを確かめたもの）に結果を渡し、元の入力に戻る（戻らない）ことを確かめる |
| `sensitive` / `not_sensitive` | 対象の入力だけを変えて実行し、結果が変わる（変わらない）ことを確かめる |
| `independent` / `not_independent` | 対象と無関係な入力だけを変えて実行し、結果が変わらない（変わる）ことを確かめる |

- 2回目の実行で変える入力の値は、同じ対象の別のケースのデータ指示から、`getValue`（そのケースの CaseNo と dataId）で取得します。値を自分で作ってはいけません。
- `deterministic` は、誤った実装でも決定的なら PASS するため、検出力が弱い判定です。これだけでケースを終えないでください。

---

# 4. 比較の相手の取り方

比較の相手は、自然言語の列に書かれたものを使います。取り方は次のとおりです。

| 比較の相手 | 取り方 |
|---|---|
| 入力データ | SUT に渡したものと同じ値（`getValue` で取得した値）。必要なら、その値から関係を作る（例：`str.value() + suffix.value()`） |
| 実行時の引数 | SUT に実際に渡した引数のオブジェクト（DTO を組み立てた場合は、組み立てたもの） |
| 依存先のスタブ | モックに `doReturn` などで指定した値 |
| 固定値 | 根拠（ドキュメントコメント、プロジェクト情報）に書かれた値だけを、リテラルで書く |
| 別の実行 | 2回目の実行の結果（第3.13節） |
| 実行前の値 | 実行前に控えた値（第3.10節・第3.11節） |

- 期待値を、SUT を実行した結果から作ってはいけません（`assertEquals(actual, actual)` のような自己参照）。
- 期待値を作るときに、SUT の処理を作り直してはいけません。期待値は、根拠に書かれた関係（「接頭辞を付ける」「要素数を返す」など）を、入力データに当てはめて作ります。
- `ツール詳細設計書_java_test_library.md` に書かれた、Mirror ID ごとの具体的な値をコードに書いてはいけません。値は必ず `getValue` で取得します。

## 4.1 比較の相手を決められない判定（保留）

点検の結果が `期待の根拠なし`（`Oracle_Inspection.md` 第6.4節）のケースは、次のように書きます。

- 書ける判定は、ほかのケースと同じように assertion・verify にします。
- 保留にする判定は、assertion にしません。テストの最後（書ける判定のすべての後）で、`Assumptions.abort` で保留にします。
- 理由には、CaseNo と、保留にした判定の番号を入れます。

```java
// 書ける判定（判定1：例外が発生しない）
String result = assertDoesNotThrow(() -> wrapper.compare(a.value(), b.value()), "CaseNo=" + CASE_NO + " 判定1");

// 保留にする判定（判定2：比較の相手を根拠から決められない）
Assumptions.abort("CaseNo=" + CASE_NO + " 判定2: 期待の根拠なし（比較の相手を決められない）");
```

- 書ける判定が FAIL すれば、テストは FAIL です。すべて PASS したときだけ、保留（スキップ）として報告されます。
- `Assumptions.abort` を、値の取得や SUT の実行より前に置いてはいけません（書ける判定まで確かめなくなります）。
- 保留にする判定を、`assertNotNull` などの弱い判定に置き換えてはいけません。期待値を推測して書いてもいけません。

---

# 5. 例

## 5.1 入力拒否のケース

テスト仕様書：

```text
Observation            Expected      FailureDiscrimination
1. input_rejection     1. occurs     1. not_occurs
```

```java
@Test
@DisplayName("TEMP_0000-0001-0002-0007_00")
void case_0001_0002_0007() {
    TestValue<String> name = TestDataHolder.runtime().getValue(CASE_NO, "name", String.class);
    assumeTrue(name.isUsable(), () -> name.state() + ": " + name.detail());

    UserServiceWrapper wrapper = new UserServiceWrapper();

    Throwable thrown = assertThrows(Throwable.class, () -> wrapper.register(name.value()), "判定1: input_rejection occurs");
    assertFalse(thrown instanceof UnstubbedCallError, "判定1: モックの応答の指定漏れ（テストの準備の誤り）");
}
```

## 5.2 正常のケース（戻り値と依存先）

テスト仕様書：

```text
Observation                Expected              FailureDiscrimination
1. input_rejection         1. not_occurs         1. occurs
2. dependency_invocation   2. invoked_exactly    2. not_invoked_exactly
3. return_value            3. equals             3. not_equals
```

自然言語の列：「2. 依存先 repository の save が1回呼ばれること」「3. 戻り値が、save の戻り値と一致すること」

```java
@Test
@DisplayName("TEMP_0000-0001-0002-0003_00")
void case_0001_0002_0003() {
    TestValue<String> name = TestDataHolder.runtime().getValue(CASE_NO, "name", String.class);
    assumeTrue(name.isUsable(), () -> name.state() + ": " + name.detail());

    UserServiceWrapper wrapper = new UserServiceWrapper();
    User saved = new User("stub-identification-001");
    doReturn(saved).when(wrapper.repository()).save(any(User.class));

    User actual = assertDoesNotThrow(() -> wrapper.register(name.value()), "判定1: input_rejection not_occurs");
    // 判定2: dependency_invocation invoked_exactly
    verify(wrapper.repository(), times(1)).save(any(User.class));
    assertEquals(saved, actual, "判定3: return_value equals");
}
```
