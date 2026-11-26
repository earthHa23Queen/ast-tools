# テスト仕様書フォーマット-鏡の原理自動化版

## 用途

- 以下に示す内容をテーブル化して利用し、別途規定するテスト用途毎に「適宜」必要であれば最適化するためのフォーマットとする。
- このファイルでは便宜上リストおよびMarkdownテーブルで示すが、基本的なフォーマットはテーブル形式とし、ExcelないしCSVとして流用可能なものとする。
- テストケースはテスト仕様書の1レコードとして扱う。
- 鏡の原理を利用するテストでは、観点IDをX軸・Y軸・Z軸に分離する。
- テスト仕様書は人間が読む仕様書であると同時に、テストデータGeneratorおよびテストコード生成時の契約データとして利用可能な形式とする。
- この文書は、テスト仕様書の書式の定義書であり、開発の正本とする（SQLite の表、取り込み、書き出し、後工程の設計が参照する）。
- テスト仕様書生成AIにはこの文書を渡さない。AIへの列の説明と書き方の規則は `Docs/20_Prompt/prompt_test_spec_generation.md`（第8章）を正本とし、列の定義はこの文書と一致させる。

## テスト仕様書フォーマット

- CaseNo
- targetId
- 大分類
- 中分類
- 小分類
- 観点ID_X
- 観点ID_Y
- 観点ID_Z
- ケース内容
- 操作手順
- 確認内容
- 確認手順
- 想定結果
- 想定結果判断基準・判断手順
- Observation
- Expected
- FailureDiscrimination
- generatorTarget
- generatorRule
- テスト実施記録（個人開発ならば不要としても可）
  - 予定日
  - 実施日
  - 実施者
  - 実施結果
- テスト再実施（個人開発ならば不要としても可）
  - 再実施要否
  - 再実施判断日
  - 再実施判断担当者
  - 再実施テスト仕様書ファイル名ないしファイルパス
- 要不要
- 備考

## テスト仕様書生成AIが出力しない列

- テスト仕様書生成AIが出力する列は28列とする（下記「CSV・Excel利用時の列順」の「AIが出力するCSV」）。
- 次の列は、AIは出力しない。
  - 要不要 … 人が記入する（AIもプログラムも記入しない）
  - CaseNoの部品（システムIDと各桁）… 取込時にSQLが採番してSQLiteのtest_specに持つ（下記「CaseNo」）。AIが付けたCaseNoは、形式と桁数だけを守ったもので、取込時に廃止する
- SQLiteから書き出すテスト仕様書（`test_spec_validation.csv`）は29列とし、SQLが採番したCaseNo、オラクルの3列の確定値、要不要を含む。

## テスト仕様書フォーマット解説

### CaseNo

- テストケースを一意に識別するケースナンバーとする。
- 形式は次のとおりとする（詳細は `case_no_rule.md`）。

```text
{システムID}_{RRRR}-{FFFF}-{MMMM}-{CCCC}_{SS}
```

例：

```text
APP-MNG-01_0000-0001-0003-0004_00
```

- テスト仕様書生成AIは、この形式と桁数だけを守ってCaseNoを付ける。
- AIが付けたCaseNoは、テスト仕様書の取込時に廃止し、SQLが採番し直す。AIのCaseNoが重複していても、取込はそのまま行う。
- SQLiteのtest_specは、CaseNoを1桁1列（システムID、RRRR・FFFF・MMMM・CCCC各4列、SS 2列）で持ち、CaseNoはビュー（`r_spec_case`）が連結して作る。

### targetId

- AST、Cleaner、SQLite VIEWによって生成されたテスト対象の一意識別子。
- `v_ai_input.targetId` をそのまま使用する。
- AIはtargetIdを変更、新規生成、要約してはならない。
- テスト仕様書、Data Generator、テストデータ、テストコードを接続する契約キーとして利用する。
- generatorTargetと同値でなければならない。

### 大分類

- 単体画面、単体API、結合画面、結合APIなど、テストの大きな粒度を記載する。

### 中分類

- 利用するシーンやプロジェクトに応じて定義する。
- 固定値とはせず、テスト対象に適した分類を使用する。

### 小分類

- 利用するシーンやプロジェクトに応じて定義する。
- テストケースの目的を識別しやすい粒度で記載する。

### 観点ID_X

- 鏡の原理X軸にリンクする観点ID。
- X軸を使用しないケースでは `-` とする。
- AIは `v_ai_input.xCandidateIds` に存在する候補以外を生成してはならない。
- 具体的なテスト値は記載しない。

### 観点ID_Y

- 鏡の原理Y軸にリンクする観点ID。
- Y軸を使用しないケースでは `-` とする。
- AIは `v_ai_input.yCandidateIds` に存在する候補以外を生成してはならない。
- min、max、length、digit、quantity等に関する具体値はData Generatorが後から生成する。

### 観点ID_Z

- 鏡の原理Z軸にリンクする観点ID。
- Z軸を使用しないケースでは `-` とする。
- AIは `v_ai_input.zCandidateIds` に存在する候補以外を生成してはならない。
- method名、field名、DTO名、annotation、methodSemanticContext等の意味情報から選択する。
- 判断できない場合に推測で選択してはならない。

### ケース内容

- 何をテストするケースであるかを自然言語で記載する。
- Mirror IDそのものの単純な言い換えではなく、対象と観点を結び付けて記載する。
- Data Generatorが生成する具体的な入力値そのものは記載しない。

### 操作手順

- テストケースを実施するための操作手順を記載する。
- プログラムを実行するだけの場合は、対象JUnitテスト、コマンド、スクリプトファイル名等を記載してよい。
- 具体的なテストデータ値は原則としてここへ直接固定記載しない。

### 確認内容

- テスト結果として何を確認するかを記載する。
- return値、exception、HTTP status、DTO、DB、ログ等、対象テストに必要な確認対象を明記する。
- オラクルの判定ごとに、何を観測するかを「n. …」の形で並べる。n は Observation の番号と同じ。

### 確認手順

- 確認内容を判断するための操作や確認方法を記載する。
- JUnitで自動判定できる場合は、assertion対象や確認方法を自然言語として記載する。

### 想定結果

- テスト実行によって想定される結果を記載する。
- テストコードの場合は、最終的にJUnit assertionへ変換可能な自然言語とする。
- ソース、AST、annotation、Mirror情報等から判断できない内容を推測で断定しない。
- オラクルの判定ごとに、正しく実装されていれば何が成り立つかを「n. …」の形で並べる。n は Expected の番号と同じ。

### 想定結果判断基準・判断手順

- 想定結果をPASSまたはFAILと判断する基準を記載する。
- 単に結果の繰り返しを書くのではなく、どの状態なら成功・失敗と判断するかを記載する。
- 必要に応じて再実行条件や追加確認条件も記載する。
- オラクルの判定ごとに、どうなっていればFAILかを「n. …」の形で並べ、FAILのときの切り分けの順を添える。n は FailureDiscrimination の番号と同じ。

### Observation・Expected・FailureDiscrimination

- テストオラクルの要素のうち、Observation（何を観測するか）、Expected（正しく実装されていれば何が成り立つか）、Failure discrimination（どうなっていればFAILか）を、オラクルのマスタのIDで表す列とする。
  4つ目の要素である Assertion / Verification（どう判定するか）は、テストコードの工程で決める。
- 役割：機械が読む／慣れた人が読める／オラクルの観点（判定の行）と紐づく／エビデンスとして残る。
- 書式：判定ごとに「n. ID」を改行（LF）で区切って並べる。n は1から始まる判定の連番で、3列で同じ n が同じ判定を表す。

```text
1. return_value
2. exception
```

- 使うID：
  - Observation … `oracle_vocabulary.csv` の `vocab_type = OBSERVATION`（観測対象）。対象ごとの候補（`ai_oracle_candidate.csv`）の中から選ぶ
  - Expected・FailureDiscrimination … `vocab_type = RELATION`（関係）
  - (観測対象, 関係) の組は、`oracle_observation_relation.csv` にあるものに限る
  - FailureDiscrimination の n 行目は、Expected の n 行目の関係の `opposite_id` とする
- 1ケースに判定を1件以上持つ（SUTの振る舞いを観測しない判定だけのケースは不可）。`return_type_property` だけの判定は不可。
- 確認内容・想定結果・想定結果判断基準・判断手順は、同じ判定を自然言語で書いた列であり、n 行目どうしが対応する。
- SQLite での扱い：
  - 取込時に、3列を1行ずつに分解して `test_spec_oracle_line` に入れる（この表は更新しない）。
  - 書式・語彙・候補・組み合わせ・反対の関係・判定の有無を、ng ビュー（`ng_oracle_format`・`ng_oracle_vocab`・`ng_oracle_candidate`・`ng_oracle_fd`・`ng_oracle_rule`）で検証する。
  - 表8-4（ケースの判定）で異常・正常と決まるケースは、入力拒否（`input_rejection` / `occurs`・`not_occurs`）の判定を SQL が確定する（`v_oracle_effective`）。AIの値との食い違いは、書き換えの記録（`test_spec_oracle_override.csv`）として残す。
  - 書き出す3列は、確定値から組み直したもの（`ex_test_spec_oracle`）とする。
- 列の位置は「想定結果判断基準・判断手順」の直後とする。

### generatorTarget

- Data Generatorが値を生成する対象を指定する。
- 必ず `targetId` と同一値とする。

```text
generatorTarget = targetId
```

- AIが独自のgeneratorTargetを作成してはならない。

### generatorRule

- Data Generatorが実行する鏡の原理のルールを機械判定可能な形式で保持する。
- 自然言語を記載してはならない。
- 観点ID_X、観点ID_Y、観点ID_Zから決定される。
- 固定形式を以下とする。

```text
X={観点ID_X}|Y={観点ID_Y}|Z={観点ID_Z}
```

例：

```text
X=-|Y=length_max_plus_1|Z=-
```

または、

```text
X=x_halfwidth_alpha|Y=length_max|Z=-
```

- 使用しない軸は `-` とする。
- generatorRule内のIDと観点ID_X、観点ID_Y、観点ID_Zは必ず一致しなければならない。
- Data Generatorは自然言語のケース内容を解析してルールを決定してはならない。
- generatorRuleのみを機械的な生成命令として使用する。

### テスト実施記録

- 個人開発の場合は省略可能とする。
- プロジェクトの運用に応じて以下を使用する。
  - 予定日
  - 実施日
  - 実施者
  - 実施結果

### テスト再実施

- 個人開発の場合は省略可能とする。
- 必要に応じて以下を使用する。
  - 再実施要否
  - 再実施判断日
  - 再実施判断担当者
  - 再実施テスト仕様書ファイル名ないしファイルパス

### 要不要

- `要` もしくは `不要` の2値のみを扱う。未記入は `-` とする。
- CaseNoを採番したテストケースについて、内容や観点IDを鑑みて不要と判断した場合は `不要`、必要な場合は `要` と記載する。
- 不要と判断したテストケースも行は削除せず、要不要で表す（採番済みのCaseNoと判断の記録を残すため）。
- 人が記入する列であり、テスト仕様書生成AIもプログラムも記入しない。

### 備考

- 他の列では表現しづらい補足事項を記載する。
- 個人開発の場合でも残してよい。

## CSV・Excel利用時の列順

AIが出力するCSV（28列。`test_spec.csv`）：

```csv
CaseNo,targetId,大分類,中分類,小分類,観点ID_X,観点ID_Y,観点ID_Z,ケース内容,操作手順,確認内容,確認手順,想定結果,想定結果判断基準・判断手順,Observation,Expected,FailureDiscrimination,generatorTarget,generatorRule,予定日,実施日,実施者,実施結果,再実施要否,再実施判断日,再実施判断担当者,再実施テスト仕様書ファイル名ないしファイルパス,備考
```

SQLiteから書き出すテスト仕様書（29列。`test_spec_validation.csv`）：上の28列の「備考」の前に「要不要」を入れたもの。

```csv
CaseNo,targetId,大分類,中分類,小分類,観点ID_X,観点ID_Y,観点ID_Z,ケース内容,操作手順,確認内容,確認手順,想定結果,想定結果判断基準・判断手順,Observation,Expected,FailureDiscrimination,generatorTarget,generatorRule,予定日,実施日,実施者,実施結果,再実施要否,再実施判断日,再実施判断担当者,再実施テスト仕様書ファイル名ないしファイルパス,要不要,備考
```

## Markdownテーブルテンプレート

| CaseNo | targetId | 大分類 | 中分類 | 小分類 | 観点ID_X | 観点ID_Y | 観点ID_Z | ケース内容 | 操作手順 | 確認内容 | 確認手順 | 想定結果 | 想定結果判断基準・判断手順 | Observation | Expected | FailureDiscrimination | generatorTarget | generatorRule | 予定日 | 実施日 | 実施者 | 実施結果 | 再実施要否 | 再実施判断日 | 再実施判断担当者 | 再実施テスト仕様書ファイル名ないしファイルパス | 要不要 | 備考 |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| - | - | - | - | - | - | - | - | - | - | - | - | - | - | - | - | - | - | X=-\|Y=-\|Z=- | - | - | - | - | - | - | - | - | - | - |