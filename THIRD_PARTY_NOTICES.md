# Third-Party Notices

ast-tools itself is licensed under the [MIT License](./LICENSE).
Some files in this repository contain material derived from third-party open source software.
Those portions are **not** covered by the MIT License; they remain under their original licenses as listed below.

---

## Apache Commons Lang

- Project: Apache Commons Lang (`org.apache.commons:commons-lang3`, 3.21.0-SNAPSHOT)
- License: Apache License, Version 2.0 — [`Docs/98_results_sample/LICENSE-Apache-2.0-commons-lang.txt`](./Docs/98_results_sample/LICENSE-Apache-2.0-commons-lang.txt)
- NOTICE: [`Docs/98_results_sample/NOTICE-commons-lang.txt`](./Docs/98_results_sample/NOTICE-commons-lang.txt)

Apache Commons Lang was used as the target of the v3 measurement (test generation and mutation testing).
The following files contain material derived from Apache Commons Lang
(for example: class and method signatures, annotations, Javadoc text, condition expressions,
test specifications and generated test code that refer to its classes,
test execution and mutation testing reports, and a copy of its `pom.xml`).

| Location | Contents |
|---|---|
| `Docs/98_results_sample/20261005/` | Inputs, outputs and measurement results of the v3 run against Apache Commons Lang |
| `Docs/V3_PIT結果の分析.md` | Analysis of the v3 results, including short excerpts of condition expressions from Apache Commons Lang |

### Modified files

The following files are modified copies of the `pom.xml` of Apache Commons Lang.
They were changed by the author of ast-tools to run the generated tests and the mutation testing:

- `Docs/98_results_sample/20261005/pom_20261005.xml`
- `environment/pom.xml` inside `Docs/98_results_sample/20261005/testcode_generation_input.tar.gz`

Main changes:

- Added the test dependency on `junit-common-library` (the runtime of ast-tools)
- Added the configuration of `pitest-maven` (target classes and tests, excluded test classes, JVM arguments, output formats)

### Trademarks

Apache, Apache Commons and Apache Commons Lang are trademarks of The Apache Software Foundation.
ast-tools is not affiliated with or endorsed by The Apache Software Foundation.

---

# サードパーティの表記（日本語）

ast-tools 自体は [MIT License](./LICENSE) で公開しています。
このリポジトリの一部のファイルには、ほかの著者のオープンソースソフトウェアに由来する内容が含まれます。
その部分には MIT License は適用されず、以下に示す元のライセンスに従います。

---

## Apache Commons Lang

- プロジェクト：Apache Commons Lang（`org.apache.commons:commons-lang3`、3.21.0-SNAPSHOT）
- ライセンス：Apache License, Version 2.0 — [`Docs/98_results_sample/LICENSE-Apache-2.0-commons-lang.txt`](./Docs/98_results_sample/LICENSE-Apache-2.0-commons-lang.txt)
- NOTICE：[`Docs/98_results_sample/NOTICE-commons-lang.txt`](./Docs/98_results_sample/NOTICE-commons-lang.txt)

Apache Commons Lang は、v3 の測定（テストの生成と変異テスト）の対象に使いました。
次のファイルには、Apache Commons Lang に由来する内容が含まれます
（例：クラスとメソッドのシグネチャ、注釈、Javadoc の本文、条件式、
そのクラスを対象にしたテスト仕様書と生成したテストコード、
テストの実行と変異テストの結果、`pom.xml` の写し）。

| 場所 | 中身 |
|---|---|
| `Docs/98_results_sample/20261005/` | Apache Commons Lang を対象にした v3 の入力・出力・測定結果 |
| `Docs/V3_PIT結果の分析.md` | v3 の結果の分析。Apache Commons Lang の条件式の短い引用を含む |

### 変更したファイル

次のファイルは、Apache Commons Lang の `pom.xml` を変更した写しです。
生成したテストと変異テストを実行するために、ast-tools の作者が変更しました。

- `Docs/98_results_sample/20261005/pom_20261005.xml`
- `Docs/98_results_sample/20261005/testcode_generation_input.tar.gz` の中の `environment/pom.xml`

主な変更：

- ast-tools のランタイム `junit-common-library` へのテストの依存を追加
- `pitest-maven` の設定（対象のクラスとテスト、除外したテストクラス、JVM の引数、出力の形式）を追加

### 商標

Apache、Apache Commons、Apache Commons Lang は、The Apache Software Foundation の商標です。
ast-tools は、The Apache Software Foundation と提携しておらず、その承認を受けたものでもありません。
