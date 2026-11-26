# SQLite ビュー依存関係・処理順の整理

V4（実装と一致させた 98本）に、オラクル表の設計を加えた（2026-10-02）。ビューは 120本になり、データ指示の作り直し（`v_data_instruction` の追加。2026-10-03）で 121本になる。 V1 の構成（第1〜10章）は変えていない。各版の差分は、下の「主な変更」に示す。

2026-11-07 の追加（2026-10-04 の変更の、本数・図・層の一覧への反映。ビューは 126本になる）

- **テスト仕様書を、CaseNo を連結した表に1回だけ投入する**
  - 表 `test_spec_data`（L1 `spec_data`）を加える。`test_spec` の CaseNo の部品の代わりに、連結した `CaseNo`（主キー）を持つ。`importTestSpec.sh` が `data_spec_to_test_spec_data.sql` で `r_spec_case` の結果を投入し（DELETE 後 INSERT）、同じ SQL の中で、オラクルの3列を確定値（`ex_test_spec_oracle`）に、要不要を、判定がすべて SQL の確定なら「要」、それ以外は「不明」に UPDATE する（確定値は一時表に1回だけ計算してから引く）
  - CaseNo を使うビュー（`v_case_target` / `v_case_judgment` / `v_oracle_judgment` / `v_data_instruction` / `v_oracle_uniform` と ng 13本）は、`spec_data` を参照する。`r_spec_case` を読むのは、`test_spec_data`・`test_spec_oracle_line` への投入の SQL（`data_spec_to_test_spec_data.sql`・`data_spec_to_test_spec_oracle.sql`）だけである
  - `s_test_spec.sql`（`exportTestSpec.sh`）は、`spec_data` をそのまま出す（3列と要不要は、取り込みのときに UPDATE 済み）
- **テストデータ指示を表に1回だけ投入する**
  - 表 `test_data_instruction`（L1 `tdi`）を加える。`importTestSpec.sh` が `data_view_to_test_data_instruction.sql` で `v_data_instruction` の結果を投入し（DELETE 後 INSERT）、`ex_data_instruction` は `tdi` を素通しで出す。(CaseNo, dataId) の重複は `ng_data_instruction` で検出するため、主キーは付けない
- インデックスを3つ加える：`idx_spec_data_target`（`test_spec_data` の targetId）・`idx_spec_data_axis`（`test_spec_data` の targetId / 観点ID_X / 観点ID_Y / 観点ID_Z）・`idx_tdi_case_data`（`test_data_instruction` の CaseNo / dataId）。`drop_index.sql` にも加える
- 下の「2026-10-04 の追加」（`ng_oracle_conflict` / `v_oracle_uniform` / `ex_oracle_uniform` ほか）を、本数・図・層の一覧に反映する
- `v_oracle_effective` の FAIL修正（AI の行の FAIL の関係を、Expected の関係の `opposite_id` に置き換える）と、`v_oracle_text` / `ex_test_spec_oracle` の要不要の列を加える（3.3(e)・3.4）
- `u_input`（L3）の、型の木の行の結合を、L3 の特例とする。修正できるなら修正する（1.2 の補足・10章の7）。`ex_container_no_child`（L6）の照合と集計も、L6 の特例とする（1.2 の補足）

V4 からの主な変更（V5）

- テスト仕様書に3列（`Observation` / `Expected` / `FailureDiscrimination`）を加える（25列 → 28列。「想定結果判断基準・判断手順」の直後）。中身は、オラクルのマスタの ID を「`n. ID`」の形で改行区切りに並べたもの。番号 n が判定の連番になる
- オラクルのマスタ3表（`oracle_vocabulary` / `oracle_observation_relation` / `oracle_stub_pattern`）、3列を1行ずつに分解した表（`test_spec_oracle_line`）、観測対象の候補のスナップショット（`test_spec_validation_oracle_candidates`）を加える
- ビューを22本加える（L1 5本・L2 2本・L4a 3本・L4b 3本・L6 4本・L5 5本。3.3(e) ほか）
  - 観測対象の候補を、メソッドの形から対象ごとに決め、AI に渡す（`ai_oracle_candidate.csv`）。候補はスナップショットで固定し、検証はスナップショットを参照する（X/Y/Z の候補と同じ仕組み）
  - 表8-4（プロンプト）の規則で、ケースの判定（異常 / 正常 / 不明）を SQL で出す。異常・正常のケースでは、入力拒否の判定を SQL が確定する。**判定の表は UPDATE しない**。AI が書いた値は表に残し、最終的に使う値（確定値）はビューで決める
  - SQL の確定値と AI の値の食い違いは、ng にせず、書き換えの記録（`test_spec_oracle_override.csv`）として残す
  - 3列の書式・語彙・候補・FAIL の関係・判定の有無を、ng 5本で検証する。`u_ng` は ng 18本を束ねる（`ng_case_no_duplicate` を外すため）
- `config.json`（言語ごと）に、AI に渡すプロジェクト情報のファイル一覧（`projectInfoFiles`。README を含む。ユーザーが書く）を加え、`packageTestSpecInput.sh` がアーカイブにコピーする（4.2）
- `exportAiInput.sh` が Cleaner の5表を全件取得の L1 のビューからそのまま書き出し、`packageTestSpecInput.sh` がアーカイブの `ast/` に入れる（オラクルの判断の参考資料。ビューは追加しない）。仕様書の書式（`test-spec-format.md`）はアーカイブに入れない（4.2）
- `test_spec_validation_inputs` の drop と、`drop_index.sql` の `idx_snapi_target` を加える（V4 時点の実装の不備）
- **CaseNo を SQL が採番する**（F102 の構造。規則は `Docs/10_DataMaster/case_no_rule.md`）。テスト仕様書生成 AI の CaseNo は、形式と桁数だけを守らせ、取込時に廃止する（重複していても、そのまま取り込む）
  - test_spec は、CaseNo を1桁1列（`CaseNo_SystemId`、`CaseNo_R1`〜`R4`・`F1`〜`F4`・`M1`〜`M4`・`C1`〜`C4`・`S1`〜`S2`）で持ち、主キーは18桁の組とする。CaseNo の文字列の列は持たない
  - L2 の `r_spec_case` が CaseNo を連結し、CaseNo を使うビューは `spec` ではなく `r_spec_case` を参照する
  - CaseNo は必ず正しい形式で一意になるため、`ng_row` の「CaseNo形式不正」と `ng_case_no_duplicate` は不要になる（`u_ng` から外す）
  - test_spec に「要不要」（人だけが記入する。既定値は `-`）を、備考の前に加える
  - 言語ごとの設定ファイル（`Java/config.json` など）の `caseNoSeparator`・`caseNoSerialDigits`・`caseNoStart` は使わない（`caseNoPrefix` はシステムID として使う）
- **データ指示（`test_data_instruction.csv`）を、Java 共通ライブラリ（Runtime）との契約に合わせて作り直す**（2026-10-03。進捗管理ファイル §5 P-15 の B）
  - 本体（ケース × 入力ノードの結合、TARGET / NORMAL、境界値の選択）を、L4b の `v_data_instruction` に移す（`u_input` を参照するため L4b）。`ex_data_instruction` は素通しにする（3.3(f)）
  - 列名 `caseNo` を `CaseNo` にする（Runtime・Evidence・test_spec と揃える）
  - TARGET 行の境界値を、ケースの Y のルート（value_length / digit_length / array_length / filename_length / filevolume_size）に合わせて出す。Y の根拠が既定値のときは、すべての convModel で既定の境界値を出す（それまでは convModel だけで選んでいたため、桁数のケースに値の範囲の境界が入りえた）。`@Digits` の下限は制約として存在しないので `-`
  - 列 `validationMinInclusive`・`validationMaxInclusive`（境界を含むか。出どころが値の範囲のときだけ）と `validationFraction`（DECIMAL の小数部の桁数）を加える
  - `ng_data_instruction` と `ex_container_no_child` の convModel `ARRAY` を `SET` に、コンテナの Y を `array_length_null` / `array_length_empty` に直す（`SET` のコンテナと、コンテナの Y が判定から漏れていた）
- 範囲は、仕様書生成の工程まで（上のデータ指示の作り直しを除く）。コード生成の工程（スタブの表、コード生成の AI が埋める観測位置・比較の相手・補助の値）は含まない

2026-10-04 の追加（オラクルの判定の偏りの検出。本数・図・層の一覧への反映は、10/04 のほかの変更（`test_spec_data`・`spec_data`・`test_data_instruction`・`tdi` など）とまとめて行う）

- `ng_oracle_conflict`（L5）を追加した。AI が書いた判定のうち、同じケースで例外が発生する判定（`occurs`・`occurs_class`）と発生しない判定（`not_occurs`）が並ぶもの、発生する判定が2つ以上あるものを検出する。`u_ng` は ng 19本を束ねる
- `v_oracle_uniform`（L4a。`spec_data` だけを参照）と `ex_oracle_uniform`（L6。素通し）を追加した。null・空 と通常の値、境界の内側と外側の組で、同じ対象のケースの3列が同じものを出す（ng ではない記録）。`refreshValidation.sh` が `s_oracle_uniform.sql` で `test_spec_oracle_uniform.csv` に出力し、組ごとの件数を表示する
- `refreshValidation.sh` が、`s_oracle_guideline.sql` で、3列が目安の判定だけのケースの件数と割合を表示する（`spec_data` を数えるだけ。ファイルには出さない）
- `s_container_no_child.sql` を追加し、`exportDataInstruction.sh` が `ex_container_no_child` を `test_data_container_no_child.csv` に出力する（4.2 の8）

V3 からの主な変更（V4）

- `ex_container_no_child`（L6）を追加した。Runtime では生成できないコンテナ（子行が出力されないもの）を、ケース × dataId で一覧にする（ng ではない）。現在、これを CSV に出力するシェルは無い
- `ng_data_instruction`（L5）を追加した。データ指示（`ex_data_instruction`）の dataId の重複と、出力されるはずの子行の欠落を検出する。`u_ng` は ng 14本を束ねる
- テスト仕様書の生成の実行順（4.2）を、現在のシェル（`packageTestSpecInput.sh` / `importTestSpec.sh` / `exportTestSpec.sh`）に合わせた。`generateTestSpecPrompt.sh` は `packageTestSpecInput.sh` に置き換わった
- 廃止したビューのうち7本（`r_x_edge` / `r_x_leaf` / `v_axis_x_element` / `v_case_no` / `v_mirror_candidate` / `u_x_element` / `ng_bound_unresolved`）は、`sqlite/view/` にファイルが残っている。本数（98本）には数えていない（4.1 の注意を参照）
- 展開回数（5章）は、V4 では数え直していない

V2 からの主な変更（V3）

- `r_obj_reason`（L2）と `ex_excluded_input`（L6）を追加した。型を確定できず生成できない入力を、理由付きで `ai_input_excluded.csv` に出す（`exportAiInput.sh` が出力）
- フィールドの `inputKey` を `filePath # className # field # fieldName` にした（`v_bound` / `v_field`）。ファイルをまたぐ同名クラスの衝突を防ぐ（問題11）
- 同じファイルの同名ネストクラス（`Builder` など）は、Cleaner が `className` を `Outer.Inner` に書き換えて区別する。SQLite のビューの参照関係は変わらない（問題11）
- 既存ビューの参照関係は V2 から変わっていない。展開回数（5.1）は数え直して V2 と一致した

V1 からの主な変更

- 案A（軸ごとの候補リスト）の採用により、`v_mirror_candidate` / `v_case_no` を廃止し、`v_axis_input` 系に置き換えた
- 軸系は `u_input` を参照する形になった（V1 の問題1は解消）
- 検証（L5）とデータ指示は、スナップショット（`snapc` / `snapt` / `snapi`）を参照する形になった（V1 の問題3は解消）
- `v_type_tree` は、階層ごとのビュー（1〜8）と `u_type_tree` に分かれた
- 層の役割と展開回数について見つかった問題（問題6〜10）は、修正済み

---

---

## 1. 前提

### 1.1 SQLiteの性質

- **ビューは実体化されない。** 参照されるたびにその定義が展開され、再計算される。
- そのため、あるビューが複数箇所から参照されると、**その回数だけ同じ計算が行われる**。
- インデックスは実テーブルにのみ効く。ビューを経由した結合でも、最終的に実テーブルの列へ到達すれば効く。
- ビュー展開には上限がある（1文あたり 65,535 回）。上流のビューを UNION ALL で何重にも展開すると超える。

この設計は「ビューを積み重ねる」構成を意図的に採っているため、実体化（テーブル化）は行わない。 したがって、**展開回数を把握したうえで、ハブになるビューを軽く保つ**ことが方針となる。

### 1.2 層と参照の向き

| 層 | 分類 | 接頭辞 | 役割 |
| --- | --- | --- | --- |
| L1 | 全件取得 | なし | テーブル1つにつき1本。他のビューを参照しない |
| L2 | 特殊行の抽出 | `r_` | 行種別・特殊値ごとに1本。フィルタと、1つの L1 の同じ行の列の連結のみ（結合しない） |
| L4 | 用途別 | `v_` | 結合・加工。1用途1ビュー |
| L3 | ユニオン | `u_` | 加工せず結合のみ |
| L6 | エクスポート | `ex_` | 外部仕様としての最終形。結合のみ |
| L5 | 検証 | `ng_` | 1観点1ビュー。0件が期待値 |

参照は **L1 → L2 → L4a → L3 → L4b → L6 → L5** の一方向のみとする。 L4 は、入力の確定（L4a）と軸の適用（L4b）に分ける。間に L3（`u_input`）が入る。

補足

- `u_axis_input` は、L4b の軸系ビュー（`v_axis_x` / `v_axis_y` / `v_axis_z` / `v_z_element`）を束ねるため、処理順では L4b の中で `v_` の後に置く。
- `u_ng` は、検証結果（`ng_*`）を束ねるビューで、処理順は L5 の末尾になる。
- `u_input`（L3）は特例として、型の木の行（深さ2以上）だけ、`v_arg` と結合して位置の列を、`v_field` と結合して境界値・null可否の列を補う（3.3(b)）。修正できるなら修正する（10章の7）。
- `ex_container_no_child`（L6）は特例として、`ex_data_instruction` と `u_input` を照合し、子ノードの状態を集計する（3.4）。

---

## 2. 全体の流れ

```mermaid
flowchart TB
    subgraph 入力
        A1[Cleaner 5CSV]
        A2[カタログ X/Y/Z]
        A3[マスタ lang/xrank/quota/zx]
        A5[オラクルのマスタ 3CSV]
        A4[config.json]
    end

    subgraph 取込
        B1[tmp テーブル]
        B2[本体テーブル]
        B3[ast_db_config]
    end

    subgraph ビュー
        C1[L1 全件取得]
        C2[L2 特殊行抽出]
        C4[L4a 入力の確定]
        C3[L3 ユニオン]
        C5[L4b 軸の適用]
        C6[L6 エクスポート]
    end

    subgraph 出力
        D1[AI入力]
        D2[データ指示]
        D3[(候補スナップショット)]
    end

    subgraph 取戻し
        E1[テスト仕様書CSV]
        E2[L5 検証]
    end

    A1 --> B1
    A2 --> B1
    A3 --> B1
    A5 --> B1
    B1 --> B2
    A4 --> B3
    B2 --> C1
    B3 --> C1
    C1 --> C2 --> C4 --> C3 --> C5 --> C6
    C6 --> D1
    C6 --> D3
    C6 --> D2
    D1 -->|AIが生成| E1
    E1 --> B1
    E1 --> E2
    D3 --> E2
    D2 --> E2
```

テスト仕様書が **AIの生成を経てDBへ戻る**点が、この構成の特徴である。 検証（L5）は、戻ってきた仕様書と、**エクスポート時点で固定した候補（スナップショット）**を突き合わせる。 オラクルの3列も、取り込み時に1行ずつに分解して DB へ戻り（`test_spec_oracle_line`）、X/Y/Z と同じく、固定した候補（観測対象）と突き合わせる。

取り込んだテスト仕様書は、CaseNo を連結した表（`test_spec_data`）に、テストデータ指示は表（`test_data_instruction`）に、取り込みのときに1回だけ投入する。検証と出力は、この2つの表を読む。

---

## 3. 層ごとの依存

### 3.1 L1 全件取得（24本）

テーブル1つに1本。他のビューを参照しない。V1 から `snapc` / `snapt` / `snapi` が加わった。V5 で、オラクルの `ovoc` / `oobsrel` / `ostub` / `sorl` / `snapo` が加わる。2026-10-04 に、`spec_data` / `tdi` が加わった。

```mermaid
flowchart LR
    T1[(source_file_level_cleaner)] --> sfc
    T2[(method_level_cleaner)] --> mlc
    T3[(field_level_cleaner)] --> flc
    T4[(type_level_cleaner)] --> tlc
    T5[(object_level_cleaner)] --> olc
    T6[(mirror_x_axis)] --> x
    T7[(mirror_y_axis)] --> y
    T8[(mirror_z_axis)] --> z
    T9[(lang_data_models)] --> lang
    T10[(x_axis_rank)] --> xrank
    T11[(quality_level_quota)] --> quota
    T12[(z_x_element)] --> zx
    T13[(ast_db_config)] --> cfg
    T14[(test_spec)] --> spec
    T15[(test_spec_validation_candidates)] --> snapc
    T16[(test_spec_validation_targets)] --> snapt
    T17[(test_spec_validation_inputs)] --> snapi
    T18[(oracle_vocabulary)] --> ovoc
    T19[(oracle_observation_relation)] --> oobsrel
    T20[(oracle_stub_pattern)] --> ostub
    T21[(test_spec_oracle_line)] --> sorl
    T22[(test_spec_validation_oracle_candidates)] --> snapo
    T23[(test_spec_data)] --> spec_data
    T24[(test_data_instruction)] --> tdi
```

オラクルの表の列

| 表 | 列 | 内容 |
| --- | --- | --- |
| `oracle_vocabulary` | n / vocab_type / vocab_id / vocab_name / group_id / opposite_id / needs_second_run / needs_partner / requires_basis / ref_format / unit_test_use / memo | 語彙（観測対象・関係・比較の相手の出どころ）。`Docs/10_DataMaster/oracle_vocabulary.csv` |
| `oracle_observation_relation` | n / observation_id / relation_id / memo | 観測対象 × 関係の、許される組み合わせ。`oracle_observation_relation.csv` |
| `oracle_stub_pattern` | n / dimension_id / pattern_id / pattern_name / memo | スタブの生成パターン。`oracle_stub_pattern.csv`。コード生成の工程で使う（マスタの取り込みを一括で行うため、ここで入れる） |
| `test_spec_oracle_line` | CaseNo / columnKind / lineNo / seq / vocabId / rawLine / parseOk | 3列を1行ずつに分解したもの。`columnKind` は OBSERVATION / EXPECTED / FAILURE。`lineNo` はセルの中の行の位置、`seq` は「`n.`」の番号、`vocabId` は ID。分解できない行は `seq` / `vocabId` を NULL、`parseOk` を 0 にして残す。主キーは (CaseNo, columnKind, lineNo) |
| `test_spec_validation_oracle_candidates` | targetId / observationId / exportedAt | エクスポート時点の、対象ごとの観測対象の候補（スナップショット） |

取り込みのときに投入する表

| 表 | 列 | 内容 |
| --- | --- | --- |
| `test_spec_data` | CaseNo / targetId / 大分類〜備考（`test_spec` の CaseNo の部品以外の列と同じ） | `r_spec_case` の結果（CaseNo を連結したテスト仕様書）。主キーは CaseNo。投入は `data_spec_to_test_spec_data.sql`（DELETE 後 INSERT）で、続けて同じ SQL が3列を確定値（`ex_test_spec_oracle`）に、要不要を「要」「不明」に UPDATE する。CaseNo を使うビューは、この表の L1（`spec_data`）を参照する |
| `test_data_instruction` | CaseNo / dataId / targetId / dataRole / convModel / mirrorX / mirrorY / mirrorZ / validationMin / validationMax / validationMinInclusive / validationMaxInclusive / validationFraction / nullable / referenceType / fixedValue / referenceValues | `v_data_instruction` の結果（テストデータ指示）。列は `ex_data_instruction` と同じ。投入は `data_view_to_test_data_instruction.sql`（DELETE 後 INSERT）。(CaseNo, dataId) の重複は `ng_data_instruction` が検出する対象のため、主キーは付けない |

`test_spec_oracle_line` は、`importTestSpec.sh` が `test_spec` を取り込んだ直後に、`data_spec_to_test_spec_oracle.sql` が作る（DELETE 後に INSERT）。文字列の分解は、この SQL の1か所だけで行い、ビューでは分解しない。セルの CR は除き、空行と `-` だけのセルは行を作らない。CaseNo は `r_spec_case` の CaseNo を使う。

test_spec の CaseNo と要不要（V5）

| 列 | 内容 |
| --- | --- |
| `CaseNo_SystemId` | システムID。取込時に `v_config` の `case_no_prefix` を入れる（L2 で連結するため、行の中に持つ） |
| `CaseNo_R1`〜`R4` / `F1`〜`F4` / `M1`〜`M4` / `C1`〜`C4` / `S1`〜`S2` | CaseNo の各桁（0〜9）。取込時に SQL が採番する（`data_tmp_to_test_spec.sql`）。主キーは18桁の組 |
| 要不要 | `要` / `不要`。人だけが記入する。既定値は `-`。備考の前に置く |

テスト仕様書生成 AI の CaseNo は `test_spec_tmp` にだけ入り、test_spec には持たない（取込時に廃止する。重複していても、そのまま取り込む）。

採番の規則（詳細は `Docs/10_DataMaster/case_no_rule.md`）

- RRRR … FFFF の上の桁。普段は `0000`。ソースファイルが 9999 を超えたら1つ進め、FFFF を `0001` から振り直す
- FFFF … テスト仕様書に現れたソースファイル（targetId の filePath）を、AST の出現順（`mlc` の `n` の最小値）に `0001` から振る
- MMMM … ソースファイルの中で、テスト仕様書に現れたメソッド（targetId）を、AST の出現順（targetId ごとの `n` の最小値）に `0001` から振る。ソースファイルが切り替わったら `0001` に戻す
- CCCC … メソッドの中で、テストケースを観点 ID の順（`x` / `y` / `z` の `n`。`-` は各軸で先頭。同じ条件の行どうしは `test_spec_tmp` の rowid の順）に `0001` から振る。メソッドが切り替わったら `0001` に戻す
- SS … 常に `00`

### 3.2 L2 特殊行の抽出（26本）

L1のみを参照する。フィルタだけで、結合はしない。V1 から `r_x_leaf` / `r_x_edge` が廃止された（`v_axis_x` が要素単位になったため）。V2 から `r_obj_reason` が加わった（型を確定できなかった理由。`ex_excluded_input` が使う）。V5 で、語彙を種類で絞り込む `r_ovoc_observation`（vocab_type = OBSERVATION）/ `r_ovoc_relation`（vocab_type = RELATION）と、CaseNo を連結する `r_spec_case` が加わる。

`r_spec_case` は、`spec` の全列に、`CaseNo`（`{CaseNo_SystemId}_{R1..R4}-{F1..F4}-{M1..M4}-{C1..C4}_{S1S2}`）を加えて出す。同じ行の列の連結だけで、ほかの表は結合しない。`r_spec_case` を読むのは、`test_spec_data`・`test_spec_oracle_line` への投入の SQL（`data_spec_to_test_spec_data.sql`・`data_spec_to_test_spec_oracle.sql`）だけである。CaseNo を使うビューは、その結果を投入した表の L1（`spec_data`）を参照する。

```mermaid
flowchart LR
    sfc --> r_file
    sfc --> r_class
    sfc --> r_import

    mlc --> r_method
    mlc --> r_struct
    mlc --> r_case
    mlc --> r_catch
    mlc --> r_arg
    mlc --> r_const
    mlc --> r_type
    mlc --> r_enum

    flc --> r_field
    flc --> r_param

    tlc --> r_type_def
    tlc --> r_extends
    tlc --> r_implements

    olc --> r_obj_root
    olc --> r_obj_child
    olc --> r_obj_reason

    x --> r_x_root
    y --> r_y_root
    z --> r_z_fixed
    z --> r_z_judge

    ovoc --> r_ovoc_observation
    ovoc --> r_ovoc_relation

    spec --> r_spec_case
```

`mlc` から8本が派生する。**`mlc` が最も参照される実テーブル**であることは変わらない。

### 3.3 L4 用途別（L4a 27本 ＋ L4b 11本）

依存が集中する層。6つの系統に分かれる。V1 から、L4a に `v_case_target`、L4b に `v_axis_list` / `u_axis_input` が加わった。V5 で、オラクル系（(e)）が加わる（L4a 3本・L4b 3本）。データ指示の作り直しで、データ指示系（(f)）が加わる（L4b 1本）。2026-10-04 に、L4a に `v_oracle_uniform`（(e)）が加わり、CaseNo を使うビューは `spec_data` を参照するようになった。

#### (a) 対象系 — テスト対象とハーネス

V1 から変更なし。

```mermaid
flowchart LR
    r_type_def --> v_type
    r_extends --> v_type
    r_implements --> v_type
    r_method --> v_method
    v_type --> v_method
    v_method --> v_target
    v_method --> v_harness
    v_target --> v_harness
    r_arg --> v_harness
    r_method --> v_method_context
    r_import --> v_method_context
    v_field --> v_collaborator
    v_target --> v_collaborator
    v_type --> v_collaborator
```

#### (b) 入力系 — 値と型と境界値（L4a）と `u_input`（L3）

型ツリーは、再帰CTEではなく**階層ごとのビュー（`v_type_tree_1`〜`_8`）**で展開し、`u_type_tree` で束ねる。 展開の深さは `ast_db_config` の `dto_expand_depth` で打ち切る。

```mermaid
flowchart LR
    r_obj_root --> v_conv
    v_type --> v_conv

    r_arg --> v_arg
    v_bound --> v_arg
    v_null_rule --> v_arg
    v_conv --> v_arg
    v_type --> v_arg

    r_field --> v_field
    v_bound --> v_field
    v_null_rule --> v_field
    v_conv --> v_field
    v_type --> v_field

    r_param --> v_bound
    r_field --> v_bound
    r_param --> v_null_rule
    v_bound --> v_null_rule
    v_conv --> v_null_rule

    v_conv --> v_type_tree_1
    v_type_tree_1 --> v_type_tree_2
    r_obj_child --> v_type_tree_2
    v_field --> v_type_tree_2
    v_type --> v_type_tree_2
    v_config --> v_type_tree_2
    v_conv --> v_type_tree_2
    v_type_tree_2 -.->|深さ3〜8も同じ形| v_type_tree_8

    v_type_tree_1 --> u_type_tree
    v_type_tree_8 --> u_type_tree

    v_arg --> u_input
    v_field --> u_input
    u_type_tree --> u_input

    cfg --> v_config
    lang --> v_default_bound
    v_config --> v_default_bound
```

`v_type_tree_2` 〜 `_8` は、いずれも前の階層・`r_obj_child`・`v_field`・`v_type`・`v_config`・`v_conv` を参照する。

`u_input` は、`v_arg`（引数）・`v_field`（フィールド）・`u_type_tree`（型の木。深さ2以上）の UNION ALL である。型の木の行は、`v_arg` と結合して位置の列（targetId など）を、`v_field` と結合して境界値・null可否の列を補う（列を揃えるための補完で、値の加工はしない）。この結合は L3 の特例である（1.2 の補足）。

#### (c) 軸系 — X/Y/Zの適用と候補の供給（L4b）と、ケースの対象の判定（L4a）

軸系は `u_input`（L3）を参照する（V1 の改善案7.2）。X/Y/Z の**直積は作らない**。 役割を次のように分けている。

- `v_axis_x` / `v_axis_y` / `v_axis_z` / `v_z_element` … 軸ごとの候補（`v_axis_z` は、要求する x_id を `seedX` として持つ）
- `u_axis_input` … 上の4つを UNION ALL するだけ（加工なし）
- `v_axis_input` … `u_axis_input` を集約する（同じ x_id が X経路と Z経路の両方から供給される場合は Z経路にする）
- `v_axis_list` … 入力ごとに、候補を1行のリストへ連結する（AI 入力用）
- `v_case_target` … ケースが対象とする入力を、スナップショット（`snapi`）で判定する

```mermaid
flowchart LR
    u_input --> v_axis_x
    xrank --> v_axis_x
    quota --> v_axis_x
    x --> v_axis_x
    v_config --> v_axis_x

    u_input --> v_axis_y
    r_y_root --> v_axis_y
    v_default_bound --> v_axis_y

    u_input --> v_axis_z
    r_z_fixed --> v_axis_z
    r_z_judge --> v_axis_z
    zx --> v_axis_z
    x --> v_axis_z

    v_axis_z --> v_z_element
    zx --> v_z_element
    x --> v_z_element

    v_axis_x --> u_axis_input
    v_z_element --> u_axis_input
    v_axis_y --> u_axis_input
    v_axis_z --> u_axis_input

    u_axis_input --> v_axis_input
    v_axis_input --> v_axis_list

    spec_data --> v_case_target
    snapi --> v_case_target
```

`u_axis_input` は、4つの供給元を**それぞれ1回だけ**参照する。

#### (d) 分岐系 — 未決事項1に関わる

V1 から変更なし。

```mermaid
flowchart LR
    r_struct --> v_branch
    r_case --> v_branch
    r_catch --> v_branch
```

#### (e) オラクル系 — 観測対象の候補（L4a）と、判定の確定（L4b）

テスト仕様書の3列（オラクルの観点）を扱う。役割を次のように分けている。

| ビュー | 層 | 参照先 | 処理 |
| --- | --- | --- | --- |
| `v_oracle_observation` | L4a | `v_target` / `v_collaborator` / `r_ovoc_observation` | 対象ごとに、使える観測対象を縦持ちで出す（targetId / observationId）。メソッドの形から**あり得ないものだけを除く**（下の表）。`unit_test_use` が USE でない観測対象は除く |
| `v_oracle_list` | L4a | `v_oracle_observation` | 対象ごとに、観測対象の候補を1行のリストへ連結する（AI 入力用。区切りは `ai_input.csv` の候補リストと同じ ` / `。並びはマスタの n の順） |
| `v_oracle_judgment` | L4a | `sorl` / `spec_data` | `sorl` の分解できた行を、(CaseNo, seq) ごとに、観測対象・Expected の関係・FAIL の関係の1行に組み直す（AI が書いた判定）。targetId は `spec_data` から付ける |
| `v_case_judgment` | L4b | `spec_data` / `v_case_target` / `u_input` / `y` | ケースの判定（異常 / 正常 / 不明）と根拠を出す。ケースの Y のルートは `y` から引く。規則は、プロンプトの表8-4（入力ごとの判定）と 8.9.2（ケースの判定）と同じ |
| `v_oracle_effective` | L4b | `v_oracle_judgment` / `v_case_judgment` / `r_ovoc_relation` | 確定値を出す（下の「確定の規則」）。列は caseNo / targetId / seq / observationId / expectedRelationId / failureRelationId / decidedBy（AI / SQL）/ changeKind（なし / 置換 / 追加 / 除外 / FAIL修正）/ AI が書いた関係 / 根拠 |
| `v_oracle_text` | L4b | `v_oracle_effective` | 確定値から、3列の文字列（「`n. ID`」の改行区切り。seq の順）を組み直す。`changeKind` が除外の行は含めない。要不要（判定がすべて SQL の確定なら 要、AI の判定が1つでもあれば 不明）も出す |
| `v_oracle_uniform` | L4a | `spec_data` | 同じ対象で、入力条件の違いが結果に現れやすい組（null・空と通常の値、境界の内側と外側）のケースどうしが、3列（Observation・Expected）まで同じものを出す。ng ではない記録 |

観測対象の候補の規則（`v_oracle_observation`）

| 観測対象 | 候補にする対象 |
| --- | --- |
| 戻り値の各種（return_value / return_field / return_path / return_container / response / return_type_property） | `isConstructor = 0` で、`returnType` が `void`・`-` 以外 |
| インスタンス生成（instance_creation） | `isConstructor = 1`、または `returnType = -` |
| 依存先（dependency_invocation / dependency_argument） | `v_collaborator` に依存先がある対象（差し込めない依存先は観測できないため） |
| 例外・入力拒否・状態変化・入力の不変・実行どうしの関係 | すべての対象 |

確定の規則（`v_oracle_effective`）

- ケースの判定が**異常**：入力拒否（input_rejection）/ 発生する（occurs）/ FAIL は発生しない（not_occurs）を、SQL が確定する
- ケースの判定が**正常**：入力拒否 / 発生しない（not_occurs）/ FAIL は発生する（occurs）を、SQL が確定する
- FAIL の関係は、Expected の関係の `opposite_id` から作る
- AI の判定に、観測対象が入力拒否の行があれば、そのうち seq が最小の行を SQL の値に置き換える（`changeKind` = 置換。値が同じなら なし）。残りの入力拒否の行は除外する（`changeKind` = 除外）。無ければ、seq を「AI の最大の seq ＋ 1」として追加する（`changeKind` = 追加）
- ケースの判定が**不明**、および入力拒否以外の行は、AI の値をそのまま使う（`decidedBy` = AI）。ただし、AI の行の FAIL の関係は、Expected の関係の `opposite_id` に置き換える（AI の値と違えば `changeKind` = FAIL修正。Expected が無いときは置き換えない）
- 判定の表（`test_spec_oracle_line`）は UPDATE しない。AI が書いた値は表に残り、食い違いは `ex_oracle_override` で記録として出る

表8-4 の規則は、プロンプトと `v_case_judgment` の2か所にある。規則を変えるときは、両方を直す。

```mermaid
flowchart LR
    v_target --> v_oracle_observation
    v_collaborator --> v_oracle_observation
    r_ovoc_observation --> v_oracle_observation
    v_oracle_observation --> v_oracle_list

    sorl --> v_oracle_judgment
    spec_data --> v_oracle_judgment

    spec_data --> v_case_judgment
    v_case_target --> v_case_judgment
    u_input --> v_case_judgment
    y --> v_case_judgment

    v_oracle_judgment --> v_oracle_effective
    v_case_judgment --> v_oracle_effective
    r_ovoc_relation --> v_oracle_effective
    v_oracle_effective --> v_oracle_text

    spec_data --> v_oracle_uniform
```

#### (f) データ指示系 — テストデータ指示の本体（L4b）

`v_data_instruction` は、JUnit Data Instruction（`test_data_instruction.csv`）の本体である。取り込みのとき（`importTestSpec.sh`）に、`data_view_to_test_data_instruction.sql` がこの結果を表 `test_data_instruction` に1回だけ投入し、`ex_data_instruction`（L6）は、その L1（`tdi`）を素通しで出す。

- 出す単位：`spec_data` の各ケース × そのテスト対象の入力ノード（引数と型ツリー。DTO 自体と生成不能なノードは出さない）
- dataRole：TARGET は `v_case_target`（スナップショット `snapi` で判定）が決めた入力。ほかは NORMAL。TARGET の行にだけ X / Y / Z を入れる
- 境界値：出どころを1つ選んでから、`validationMin` / `validationMax` / `validationMinInclusive` / `validationMaxInclusive` を取り出す

| 行 | 境界値の出どころ |
| --- | --- |
| TARGET で Y を持つ | ケースの Y のルート（`r_y_root`）に合わせる。Y の根拠が既定値なら `v_case_target` の既定の境界値。value_length は NUMBER / DECIMAL が値の範囲（VALUE）、STRING / CHAR が文字数（LENGTH。無ければ SIZE）。array_length は SIZE。digit_length は桁数（上限は整数部の桁数。下限は制約として存在しないので `-`）。filename_length / filevolume_size は、スロットが無いため常に既定値 |
| それ以外（NORMAL 行、Y を持たない TARGET 行） | convModel で選ぶ（NUMBER / DECIMAL は VALUE、STRING / CHAR は LENGTH → SIZE、コンテナは SIZE） |

- 未解決・該当なしは `-`（AI に委ねる。`lang_data_models` の値で代替しない）
- `validationMinInclusive` / `validationMaxInclusive`：出どころが VALUE のときだけ、Cleaner の値（1 = 含む / 0 = 含まない / `-` = 属性なし）。ほかは `-`
- `validationFraction`：DECIMAL で桁数が確定のとき、小数部の桁数。ほかは `-`
- `u_input` は1回だけ参照する（CTE）

```mermaid
flowchart LR
    spec_data --> v_data_instruction
    u_input --> v_data_instruction
    v_case_target --> v_data_instruction
    r_y_root --> v_data_instruction
    v_type --> v_data_instruction
    r_enum --> v_data_instruction
```

### 3.4 L3 ユニオン（3本）とL6 エクスポート（16本）

L3 は `u_type_tree` / `u_input` / `u_ng`。`u_type_tree` と `u_input` は 3.3(b)、`u_ng` は 3.5 に示した。 V1 の `u_axis` は削除し、`u_type_tree` と `u_ng` を数えている。 軸ごとのユニオン `u_axis_input` は、L4b の軸系ビューの後に置く（1.2 の補足）。

```mermaid
flowchart LR
    v_target --> ex_target
    v_harness --> ex_target
    v_method_context --> ex_target

    u_input --> ex_input
    v_target --> ex_input

    u_input --> ex_input_tree
    v_target --> ex_input_tree

    v_collaborator --> ex_collaborator

    v_axis_input --> ex_mirror_candidate

    v_branch --> ex_branch
    v_target --> ex_branch
    v_config --> ex_prompt_header

    v_axis_list --> ex_ai_input
    ex_target --> ex_ai_input
    u_input --> ex_ai_input

    u_input --> ex_excluded_input
    ex_target --> ex_excluded_input
    r_obj_reason --> ex_excluded_input

    tdi --> ex_data_instruction

    ex_data_instruction --> ex_container_no_child
    u_input --> ex_container_no_child

    v_oracle_observation --> ex_oracle_candidate
    v_oracle_list --> ex_ai_oracle_input
    v_oracle_effective --> ex_oracle_override
    v_oracle_text --> ex_test_spec_oracle
    v_oracle_uniform --> ex_oracle_uniform
```

オラクル系の L6 は、いずれも素通し（または絞り込み）だけである。

- `ex_oracle_candidate`：観測対象の候補（縦持ち）。**スナップショット `test_spec_validation_oracle_candidates` の元**になる
- `ex_ai_oracle_input`：観測対象の候補のリスト。`ai_oracle_candidate.csv`（targetId / observationCandidateIds）として AI に渡す。スナップショットと同じ `v_oracle_observation` から作るため、**AI が見た候補と検証が使う候補は一致する**
- `ex_oracle_override`：`v_oracle_effective` のうち `changeKind` が なし 以外の行（書き換えの記録）。`test_spec_oracle_override.csv` に出す
- `ex_test_spec_oracle`：組み直した3列と要不要（caseNo / Observation / Expected / FailureDiscrimination / 要不要）。`data_spec_to_test_spec_data.sql` が、`test_spec_data` の3列と要不要をこの値で UPDATE する（判定が1つも無いケースは、3列を `-`、要不要を 不明 にする）。`s_test_spec.sql` は `spec_data` をそのまま出す
- `ex_oracle_uniform`：`v_oracle_uniform` の素通し。`refreshValidation.sh` が `s_oracle_uniform.sql` で `test_spec_oracle_uniform.csv` に出す

`ex_ai_input` は結合のみ、`ex_data_instruction` は `tdi`（`v_data_instruction`（3.3(f)）の結果を投入した表）の素通しのビューである。 `ex_container_no_child` は、コンテナ（convModel が COLLECTION / SET / MAP）のうち、Runtime が取りに行く子行（`[]`、または `{key}` / `{value}`）が `ex_data_instruction` に出ていないものを、子ノードの状態（DTO / 生成不能 / 子ノードなし）付きで出す。Runtime の getValue では組み立てられない範囲を、ケース単位で把握するための一覧である（ng ではない）。`ex_data_instruction` と `u_input` は、CTE で1回ずつだけ参照する。2026-10-04 から、`exportDataInstruction.sh` が `s_container_no_child.sql` で `test_data_container_no_child.csv` に出力し、コード生成の AI に渡す（要素数はランタイムの `getContainerSize` で取得し、要素は生成するコードが作る）。 `ex_excluded_input` は、`ai_input.csv` に載らない入力（`typeState` が UNRESOLVED / PARSE_ERROR の引数・型ツリーのノード）を、`unresolvedReason`（TYPE_VARIABLE / WILDCARD / UNKNOWN_TYPE）付きで出す。`ai_input.csv` と `ai_target.csv` の列・行は変えない。理由は `r_obj_reason` が `(rootId, rawType)` 単位で持つ（`u_input` に `nodeId` が無いため）。 `ex_mirror_candidate` は `v_axis_input` を素通しし、**スナップショットの元**になる （`exportAiInput.sh` が、入力単位のスナップショット `test_spec_validation_inputs` へ1回だけ投入し、対象単位の表はそこから集約する）。 AI 入力とスナップショットは、同じ `v_axis_input` から作られるため、**AI が見た候補と検証が使う候補は一致する**。

### 3.5 L5 検証（ng 19本 ＋ `u_ng`）

`spec_data`（AIが生成して戻した仕様書に、SQL が採番した CaseNo を付けて投入した表）と、エクスポート時点で固定したスナップショットを突き合わせる。 ng は19本と、それを束ねる `u_ng` で20本になる（V1 の `ng_bound_unresolved` は廃止。V4 で `ng_data_instruction` を、V5 でオラクルの ng 5本を追加し、`ng_case_no_duplicate` を外した。2026-10-04 に `ng_oracle_conflict` を追加した）。

V5 で CaseNo を SQL が採番するようにしたため、CaseNo は必ず正しい形式で一意になる。`ng_row` からは「CaseNo形式不正」の検査を外し、`ng_case_no_duplicate`（CaseNo の重複）は `u_ng` から外す（ファイルは削除の対象）。

```mermaid
flowchart LR
    spec_data --> ng_required
    spec_data --> ng_row
    spec_data --> ng_case_duplicate

    spec_data --> ng_target
    snapt --> ng_target

    spec_data --> ng_x
    snapc --> ng_x

    spec_data --> ng_y
    snapc --> ng_y
    spec_data --> ng_y_coverage
    snapc --> ng_y_coverage

    spec_data --> ng_z
    snapc --> ng_z
    spec_data --> ng_z_kind
    snapc --> ng_z_kind

    spec_data --> ng_quota
    snapc --> ng_quota
    quota --> ng_quota
    xrank --> ng_quota
    v_config --> ng_quota

    spec_data --> ng_generator_rule
    spec_data --> ng_generator_target
    ex_data_instruction --> ng_generator_target

    ex_data_instruction --> ng_data_instruction
    u_input --> ng_data_instruction

    sorl --> ng_oracle_format
    sorl --> ng_oracle_vocab
    ovoc --> ng_oracle_vocab
    v_oracle_judgment --> ng_oracle_candidate
    snapo --> ng_oracle_candidate
    oobsrel --> ng_oracle_candidate
    v_oracle_judgment --> ng_oracle_fd
    r_ovoc_relation --> ng_oracle_fd
    spec_data --> ng_oracle_rule
    v_oracle_judgment --> ng_oracle_rule
    v_oracle_judgment --> ng_oracle_conflict

    ng_required --> u_ng
    ng_row --> u_ng
    ng_target --> u_ng
    ng_x --> u_ng
    ng_y --> u_ng
    ng_z --> u_ng
    ng_case_duplicate --> u_ng
    ng_y_coverage --> u_ng
    ng_generator_rule --> u_ng
    ng_generator_target --> u_ng
    ng_z_kind --> u_ng
    ng_quota --> u_ng
    ng_data_instruction --> u_ng
    ng_oracle_format --> u_ng
    ng_oracle_vocab --> u_ng
    ng_oracle_candidate --> u_ng
    ng_oracle_fd --> u_ng
    ng_oracle_rule --> u_ng
    ng_oracle_conflict --> u_ng
```

`ng_generator_target` は `ex_data_instruction` を経由するが、その TARGET の判定（`v_case_target`）もスナップショット（`snapi`）を参照する。`ex_data_instruction` は、取り込みのときに投入した `test_data_instruction`（`tdi`）を読む。 **候補（X/Y/Z）と対象の照合は、すべての `ng_*` が、現在の候補を再計算せず、エクスポート時点のスナップショットだけを参照する。**

`ng_data_instruction` は、データ指示が Runtime で実行不能になる状態を検出する。理由は次の2つ。

- dataId重複：(caseNo, dataId) が2件以上ある（Runtime の CSV の読み込みで例外になり、全ケースが実行不能になる）
- 子行欠落：コンテナ行に対して Runtime が取りに行く子行が、`u_input` に生成可能な子ノードがあるのに出力されていない

子ノードが DTO・生成不能で、もともと出力されないものは対象外で、`ex_container_no_child`（L6）が一覧にする。`u_input` は、生成可能な子ノードの判定のために1回だけ参照する。

オラクルの ng 6本は、**AI が書いた値**（`sorl` / `v_oracle_judgment`）を検査する。SQL が確定する値との食い違いは ng にしない（`ex_oracle_override` の記録になる）。

| ng | 検出するもの |
| --- | --- |
| `ng_oracle_format` | 分解できない行（`parseOk` = 0）、同じ列の中の seq の重複、seq が 1 から連続していない、3列の seq の集合が一致しない |
| `ng_oracle_vocab` | マスタに無い ID、列に合わない種類の ID（Observation の列に関係の ID、Expected・FailureDiscrimination の列に観測対象の ID）、`unit_test_use` が USE でない観測対象 |
| `ng_oracle_candidate` | その対象の候補（スナップショット `snapo`）に無い観測対象、組み合わせのマスタ（`oobsrel`）で許されない（観測対象, Expected の関係）・（観測対象, FAIL の関係） |
| `ng_oracle_fd` | FAIL の関係が、Expected の関係の `opposite_id` と一致しない |
| `ng_oracle_rule` | 判定が1つも無いケース（R3）、判定が戻り値の型の性質（return_type_property）だけのケース |
| `ng_oracle_conflict` | 同じケースで、例外が発生する判定（`occurs`・`occurs_class`）と発生しない判定（`not_occurs`）が並ぶもの、発生する判定が2つ以上あるもの |

`u_ng` の列（ngName / caseNo / targetId / detail）は変えない。観測対象の候補の照合も、スナップショット（`snapo`）だけを参照する。

---

## 4. 処理順

### 4.1 データベース構築の順

1. **テーブル作成**（B1〜B3）
2. Cleaner 5テーブル（本体・tmp。`object_level_cleaner` は `unresolvedReason`、`field_level_cleaner` は `isStatic` / `accessModifier` を末尾の列に持つ）
3. カタログ・マスタ（X/Y/Z、lang、xrank、quota、zx、オラクルの3表）
4. 設定（ast_db_config）
5. テスト仕様書系（test_spec、test_spec_oracle_line、test_spec_data、test_data_instruction、検証用スナップショット4表）
6. インデックス
7. **データ取り込み**（B4）
8. CSV → tmp
9. tmp → 本体（型変換）
10. config.json → ast_db_config（`setConfig.sh`。実行のたびに DELETE + INSERT）
11. **ビュー作成**（B5〜B10。`createViews.sh`）
12. L1（24本）
13. L2（26本）
14. L4a（27本）
15. L3（`u_type_tree` → `u_input`）
16. L4b（`v_axis_x` / `v_axis_y` / `v_axis_z` / `v_z_element` / `u_axis_input` / `v_axis_input` / `v_axis_list` / `v_case_judgment` / `v_oracle_effective` / `v_oracle_text` / `v_data_instruction`）
17. L6（16本）
18. L5（`ng_*` 20本 → `u_ng`。`u_ng` が束ねるのは19本）

`createViews.sh` の L4b は名前を固定で指定しているため、`v_case_judgment` / `v_oracle_effective` / `v_oracle_text` をこの順で固定リストに加える（`v_*` のパターンで集める L4a からは除かれる）。データ指示の作り直しで、`v_data_instruction` を末尾に加える。`dropViews.sh` は変えない。 drop は、新しい表ごとに `drop/drop_*.sql` を作る（`test_spec_validation_inputs` の drop も、ここで加える）。`drop_index.sql` には、新しいインデックスと `idx_snapi_target` の drop を加える。

削除は逆順（L5 → L6 → L4b・L3・L4a → L2 → L1 → テーブル）。 SQL のビュー定義を変えたときは、`dropViews.sh` → `createViews.sh` → `exportAiInput.sh` の順に実行する。

初期化は `resetAll.sh` で行う。実行順は `dropViews.sh` → `dropIndexes.sh` → `dropTables.sh` → `createTables.sh` → `createIndexes.sh` → `createViews.sh` → `importMaster.sh` → `importCleaner.sh` → `setConfig.sh`。

注意：`createViews.sh` は、L1・L2・L4a・L6・L5 をファイル名のパターン（接頭辞なし・`r_*`・`v_*`・`ex_*`・`ng_*`）で集めて作成する（L3 と L4b は名前を固定で指定）。そのため、`u_ng` から外した `ng_case_no_duplicate` も、DB に作成される。

### 4.2 テスト生成の実行順

1. `setConfig.sh` で config.json（品質レベル・言語・展開の深さ・プロジェクト情報のファイル一覧など）を投入する。CaseNo のシステムID は、言語ごとの設定ファイル（`Java/config.json` など）の `caseNoPrefix` を `case_no_prefix` として入れる（`caseNoSeparator`・`caseNoSerialDigits`・`caseNoStart` は V5 で使わなくなる）。プロジェクト情報は、`config.json` の `projectInfoFiles`（README を含むファイルの絶対パスの配列。ユーザーが書く）を、`ast_db_config` の `project_info_files`（JSON の配列の文字列）として入れる（`setConfig.sh` と `set_ast_db_config.sql` に1項目を加える）
2. `packageTestSpecInput.sh` を実行する。内部で `exportAiInput.sh` を実行し、次の 2-1〜2-5 を行う
   1. **対象・候補のスナップショットを固定する**（`snapshot_validation_targets.sql` → `snapshot_validation_candidates.sql` → `snapshot_validation_oracle_candidates.sql`。候補は、入力単位の表へ `ex_mirror_candidate` から1回投入し、対象単位の表はそこから集約する。観測対象の候補は `ex_oracle_candidate` から投入する）
   2. `ex_ai_input` を CSV に出力する（`s_ai_input.sql` → `ai_input.csv`。入力1件＝1行。X/Y/Z の候補リスト付き）
   3. `ex_target` / `ex_collaborator` / `ex_excluded_input` を CSV に出力する（`ai_target.csv` / `ai_collaborator.csv` / `ai_input_excluded.csv`）
   4. `ex_ai_oracle_input` を CSV に出力する（`ai_oracle_candidate.csv`。対象1件＝1行。観測対象の候補リスト付き）
   5. Cleaner の5表を、全件を取得する L1 のビュー（`sfc` / `mlc` / `flc` / `tlc` / `olc`）からそのまま CSV に出力する（`SQLite/results/ai_ast/` に、Cleaner の出力と同じファイル名で）。AI に渡すための L6 のビューは作らない（全件をそのまま渡すため、L1 で足りる）
3. `packageTestSpecInput.sh` が、次のものを `test_spec_generation_input.tar.gz` にまとめる
   - プロンプト（`prompt_test_spec_generation.md`）・鏡の原理の仕様とカタログ・品質の表・CaseNo の規則（`case_no_rule.md`。差し込むのはシステムID の `{{CASE_NO_PREFIX}}` だけ）。仕様書の書式（`test-spec-format.md`）は入れない（AI への列の説明はプロンプトの第8章）
   - オラクルのマスタ2つ（`oracle_vocabulary.csv` / `oracle_observation_relation.csv`）
   - 2 の5つの CSV
   - オラクルのマスタは `oracle/`、`ai_oracle_candidate.csv` は `input/` に置く
   - 2-5 の Cleaner の5つの CSV は `ast/` に置く（オラクルの判断の参考資料）
   - プロジェクト情報：`v_config` の `project_info_files` の各ファイルを、`project/` に、一覧の順番を頭に付けた名前（例：`01_README.md`）で、内容を変えずにコピーする。一覧が空のとき、ファイルが見つからないときは、警告を表示して続行する（エラーにはしない）
4. 3 のアーカイブを、手作業で AI（チャット）に添付し、AI がテスト仕様書 CSV（`test_spec.csv`）を生成する（AI は CaseNo の形式と桁数だけを守る。正式な CaseNo は 5 の取込で SQL が採番する）
5. `test_spec.csv` を `SQLite/results/` に置き、`importTestSpec.sh` を実行する。見出し行（28列）とスナップショットの有無を確かめたうえで、`test_spec` を入れ替える（DELETE 後に取り込む）。AI の CaseNo は検査せず、重複していてもそのまま一時表に取り込み、本体へ移すときに廃止して、SQL が CaseNo を採番する（3.1。`data_tmp_to_test_spec.sql`）。続けて `data_spec_to_test_spec_oracle.sql` で3列を `test_spec_oracle_line` に分解する。続けて `data_spec_to_test_spec_data.sql` で、`r_spec_case` の結果を `test_spec_data` に投入し、3列を確定値（`ex_test_spec_oracle`）に、要不要を「要」（判定がすべて SQL の確定）または「不明」に UPDATE する。続けて `data_view_to_test_data_instruction.sql` で、`v_data_instruction` の結果を `test_data_instruction` に投入する。最後に `refreshValidation.sh` を実行する
6. `refreshValidation.sh` が L5（`u_ng`）を実行し、`test_spec_validation_ng.csv` に出力する。あわせて、書き換えの記録（`s_oracle_override.sql` → `test_spec_oracle_override.csv`）と、判定が同じ組の記録（`s_oracle_uniform.sql` → `test_spec_oracle_uniform.csv`）を出力し、目安の判定だけのケースの件数（`s_oracle_guideline.sql`）を表示する（2026-10-04 追加）
7. `exportTestSpec.sh` で、`spec_data` を `test_spec_validation.csv` に出力する（コード生成の入力（9）に必要）。3列と要不要は、5 で UPDATE した値をそのまま出す。CaseNo を先頭の列に、要不要を備考の前に置き、並びは CaseNo の順とする
8. `exportDataInstruction.sh` で `ex_data_instruction`（`tdi` の素通し。中身は 5 で投入した `v_data_instruction` の結果）を `test_data_instruction.csv` に出力する（テストデータ指示）。あわせて、要素の子行を出力しないコンテナの一覧（`s_container_no_child.sql` → `ex_container_no_child`）を `test_data_container_no_child.csv` に出力する（2026-10-04 追加）
9. `BackendTest/packageTestCodeInput.sh` で、6〜8 の出力（テスト仕様書・ng・書き換えの記録・テストデータ指示・要素の子行を出力しないコンテナの一覧）と、仕様書生成のアーカイブの作業ディレクトリの一部などを、コード生成の入力アーカイブ（`testcode_generation_input.tar.gz`）にまとめ、JUnit 生成 AI に渡す（アーカイブの構成は、コード生成のプロンプトの第1.1節による）

**2-1 のスナップショットは、AI 入力の出力と必ず同時に行う。** 5 の取り込み後に、`exportAiInput.sh`（または `packageTestSpecInput.sh`）だけを単独で再実行してはいけない。

5 の取り込みと 6 の検証・8 の出力は、同じDBに対して行われる。 L5 はスナップショットを、`ex_data_instruction` は 5 で投入した `test_data_instruction` を参照するため、候補の計算は再実行されない。

`importMaster.sh` は、オラクルのマスタ3つ（`Docs/10_DataMaster/oracle_*.csv`）も取り込む（`data_tmp_to_oracle_*.sql`）。`oracle_stub_pattern.csv` は、コード生成の工程で使うため、仕様書生成のアーカイブには入れない。

---

## 5. 評価回数の分析

ビュー定義の参照関係から、各ビューが何回展開されるかを数えた（直接・間接の合計）。 V3 の数値は、現行の SQL（96本）の `FROM` / `JOIN` から数え直したもので、V2 の値と一致した（`ex_ai_input` を1回実行したときの展開回数）。 `EXPLAIN QUERY PLAN` で確認できた範囲（`u_input`・`u_type_tree` など）は、数え方と一致した。 `v_conv` などは、実行計画上の表示（454回）が数え方（500回）と近い値になった。

V4 で追加した `ex_container_no_child` と `ng_data_instruction` は、`ex_ai_input` の展開には関わらないため、5.1 の表は変わらない。 ただし、`u_ng`（L5 全体）は `ng_data_instruction` を通じて `u_input` と `ex_data_instruction` を参照するため、5.1 の下に書いた `u_ng` の展開回数は変わっている可能性がある（V4 では数え直していない）。

V5 のオラクル系も、`ex_ai_input` の展開には関わらない。`u_input` を参照するのは `v_case_judgment` だけで、`v_oracle_effective` → `v_oracle_text` / `ex_oracle_override` の経路で1回ずつ展開される。オラクルの ng 5本は、`u_input` を参照しない（`v_oracle_judgment` は `sorl` / `spec_data` だけを参照する）。数値は、実装後に数える。

`ex_data_instruction` は表（`tdi`）を読むため、データ指示の出力（`s_data_instruction.sql`）では `u_input` を展開しない。`v_data_instruction` の展開は、取り込みのとき（`data_view_to_test_data_instruction.sql`）の1回である。CaseNo を使うビューは、表（`spec_data`）を読む。`ng_data_instruction`・`ex_container_no_child` は、`u_input` を1回参照する。

### 5.1 参照が集中するビュー

`ex_ai_input` を1回実行したときの展開回数。

| ビュー | V1 | 修正前 | 現在 | 主な参照元 |
| --- | --- | --- | --- | --- |
| `u_input` | ― | 7 | **5** | `v_axis_x` / `v_axis_y` / `v_axis_z` / `v_z_element`（`v_axis_z` 経由）、`ex_ai_input` |
| `u_type_tree` | ― | 7 | **5** | `u_input` の展開ごとに1回 |
| `v_conv` | 6 | 700 | **500** | `v_arg`、`v_field`、`v_type_tree_1`〜`_8` |
| `v_type` | 10 | 1,320 | **944** | `v_conv`、`v_field`、`v_type_tree_2`〜`_8` ほか |
| `v_field` | ― | 210 | 150 | `v_type_tree_2`〜`_8`（各階層で1回）、`u_input` |
| `v_bound` | ― | 448 | 320 | `v_arg`、`v_field`、`v_null_rule` |
| `r_type_def` | ― | 1,320 | 944 | `v_type` の展開ごとに1回 |
| `tlc` | ― | 3,960 | 2,832 | `r_type_def`・`r_extends`・`r_implements` 経由 |
| `mlc` | 多数 | 23 | 19 | `r_*` 経由 |

`ex_excluded_input` も、`u_input` を1回参照する（`v_conv` 100回、`v_type` 192回、`mlc` 11回。`ex_target` 経由の分を含む）。 `u_ng`（L5 全体）は、`u_input` を1回参照するだけになった （`v_conv` 100回、`v_type` 189回。修正前は `ex_ai_input` と同じ規模）。

**V1 と比べると、桁が変わっている。** `u_input` を1回展開するたびに、型ツリーの8階層が `v_conv` / `v_field` / `v_type` を参照するため、 `v_conv` は約100回、`v_type` は約190回展開される。 展開回数が多くても、SQLite が途中結果を実体化（MATERIALIZE）するため、実行時間は展開回数に比例しない。

### 5.2 増幅の経路

```mermaid
flowchart TB
    ex[ex_ai_input] --> vl[v_axis_list]
    ex --> ext[ex_target]
    ex --> ui0[u_input]

    vl --> vai[v_axis_input]
    vai --> uai[u_axis_input]

    uai --> vax[v_axis_x]
    uai --> vze[v_z_element]
    uai --> vay[v_axis_y]
    uai --> vaz[v_axis_z]
    vze --> vaz2[v_axis_z]

    vax --> ui1[u_input]
    vay --> ui2[u_input]
    vaz --> ui3[u_input]
    vaz2 --> ui4[u_input]

    ui1 --> utt[u_type_tree]
    utt --> lv[v_type_tree_1〜8]
    lv --> vc[v_conv / v_field / v_type]
```

`u_input` は、`u_axis_input` の下で4回、`ex_ai_input` の直接参照を加えて5回展開される（修正前は7回）。 `v_axis_z` が2回展開されるのは、`u_axis_input` が `v_axis_z` と `v_z_element`（内部で `v_axis_z` を参照）を別々に参照するためで、 軸ごとの候補と、Z が要求する要素の供給を分けている構造による。

参考として、commons-lang（品質レベル9、`dto_expand_depth`=3）の、V2 時点の検証環境での実測値を示す（ご自身の環境の時間とは異なる。V3 では再計測していない）。

| 対象 | 行数 | 修正前 | 現在 |
| --- | --- | --- | --- |
| `u_input` | 19,827 | 9秒 | 9秒 |
| `v_axis_input` | 329,418 | 52秒 | 40秒 |
| `v_axis_list` | 10,232 | ― | 41秒 |
| `ex_ai_input`（CSV 出力まで） | 9,261 | 約130秒 | 約120秒 |
| スナップショット | 入力単位 329,418（X 102,927 / Y 50,297 / Z 176,194）、対象単位 X 27,213 / Y 19,127 / Z 51,880 | 87秒 | 47秒 |
| `u_ng`（疑似仕様書6件） | ― | 60秒 | 約6秒 |
| `ex_data_instruction`（同） | ― | 60秒 | 約5秒 |

`v_axis_input` の Z 候補は、同じ入力に同じ z_id が重複していた12行を集約したため、修正前（176,206行）より12行少ない。

### 5.3 v_type_tree の内部

実装は、階層ごとのビューである（再帰CTEではない）。

- `v_type_tree_1`：根。`v_conv` を参照する
- `v_type_tree_2`〜`_8`：前の階層 ＋ `r_obj_child` ＋ `v_field` ＋ `v_type` ＋ `v_config` ＋ `v_conv`
- 深さは `v_config` の `dto_expand_depth` で打ち切る

DTO の型が広い（フィールドが多い）場合や、型が循環している場合は、階層が進むごとに行数が急増する。 commons-lang の実測では、階層ごとの行数は 6,186 → 3,356 → 8,992 → 71,829（深さ1〜4）となった。 循環の検出（祖先の型のチェック）は行っていないため、深さ8では再帰型で爆発する。実測時は `dto_expand_depth`=3 で運用していた（現在の値は config.json による）。

`dto_expand_depth` が未設定のとき、`v_type_tree_2`〜`_8` の `WHERE` が NULL になり、展開されない（既知の不具合。`setConfig.sh` が必ず投入するため、通常は顕在化しない）。

---

## 6. 整理して見つかった問題

V1 の問題1〜5の状況と、その後に見つかった問題6〜11、およびその修正結果を示す。

| 問題 | 内容 | 状況 |
| --- | --- | --- |
| 1 | 層の順序が逆転している | **解消** |
| 2 | `v_conv` と `v_type` の多重評価 | **未解決（型ツリーの階層ビューに由来）** |
| 3 | 検証層が生成側を再計算する | **解消** |
| 4 | `u_axis` の用途が不明 | **解消（削除）** |
| 5 | `r_type_def` の定義が曖昧 | **解消（DISTINCT）** |
| 6 | `v_axis_input` がユニオンと加工を兼ねる | **解消** |
| 7 | `ex_ai_input`（L6）が加工をしている | **解消** |
| 8 | `ex_data_instruction`（L6）に照合のロジックがある | **解消** |
| 9 | `u_x_element` が2回展開される | **解消** |
| 10 | 検証用スナップショットが入力（inputKey）を持たない | **解消** |
| 11 | 同名クラスのキー衝突で、結合の行が増える | **解消** |
| 12 | 解析対象外の総称型の型引数が、要素として展開される | **保留** |

### 問題1：層の順序が逆転している（解消）

V1 では、軸系が `v_conv`（L4）を参照し、「入力1件」の集合（`u_input`、L3）と別経路で入力を再構築していた。 現在は `v_axis_x` / `v_axis_y` / `v_axis_z` がいずれも `u_input` を参照するため、 **DTO展開で生まれたノードにも、軸が適用される**ことが保証される。

### 問題2：`v_conv` と `v_type` の多重評価（未解決）

問題1の解消により、軸系の `v_conv` 参照は無くなった。 一方で、型ツリーが8階層のビューになり、各階層が `v_conv` / `v_field` / `v_type` を参照するため、 展開回数は V1 の `v_conv` 6回・`v_type` 10回から、**500回・944回**に増えた（5.1。問題9の修正で、700回・1,320回から減っている）。 `u_input` の展開回数（5回）に比例するため、`u_input` を参照するビューを減らすほど減る。

### 問題3：検証層が生成側を再計算する（解消）

`ng_x` / `ng_y` / `ng_z` / `ng_y_coverage` / `ng_z_kind` / `ng_quota` / `ng_target` は、スナップショット（`snapc` / `snapt`）を参照する。 `ng_generator_target` も、`ex_data_instruction` の TARGET の判定（`v_case_target`）がスナップショット（`snapi`）を参照するため、 現在の候補を再計算しない。**AIが見た候補と、検証が使う候補は一致する。** 検証の実行時間も、約60秒から約6秒に短縮された。

### 問題4：`u_axis` の用途が不明（解消）

削除した。

### 問題5：`r_type_def` の定義が曖昧（解消）

`DISTINCT` による重複排除に修正した。継承を持つ型も漏れない。

### 問題6：`v_axis_input` がユニオンと加工を兼ねる（解消）

3つに分けた。

- `u_axis_input`（`u_`）：X経路・Z経路・Y・Z を UNION ALL するだけ。各供給元を1回だけ参照する
- `v_axis_input`（`v_`）：`u_axis_input` を集約する（同じ x_id の Z経路の優先）
- `v_axis_z`：Z が要求する x_id（`seedX`）を持つ（V1 では、Z のシードの集約を `v_axis_input` が行っていた）

### 問題7：`ex_ai_input`（L6）が加工をしている（解消）

候補リストの連結と、詳細文字列の組み立てを、L4b の `v_axis_list` に移した。 `ex_ai_input` は、`v_axis_list` / `u_input` / `ex_target` の結合のみである。 出力（`ai_input.csv`）は、修正前と完全に一致した。

### 問題8：`ex_data_instruction`（L6）に照合のロジックがある（解消）

ケースと候補との照合（TARGET の判定）を、L4a の `v_case_target` に移した。 `ex_data_instruction` は、`spec` / `v_case_target` / `u_input` などの結合のみである。 データ指示の作り直し（2026-10-03）で、ケースの Y に合わせて境界値を選ぶ判断が加わったため、本体を L4b の `v_data_instruction` に移し、`ex_data_instruction` は素通しにした（3.3(f)）。

### 問題9：`u_x_element` が2回展開される（解消）

`u_x_element` を廃止し、`u_axis_input` に置き換えた。 X 側の pair と Z 側のシードを、別々の集約で求めるのをやめ、 Z 側のシードは `v_axis_z`（`seedX`）、X 側の pair は `v_z_element` の z_id から得る。 `u_input` の展開は、7回から5回になった。

### 問題10：スナップショットが入力（inputKey）を持たない（解消）

入力単位の表 `test_spec_validation_inputs`（L1 は `snapi`）を追加した。 `test_spec_validation_candidates`（対象単位）は、この表から集約して作る。 これにより、TARGET の判定（`v_case_target`）が、現在の候補ではなくスナップショットで行える。 スナップショットの投入は、`ex_mirror_candidate` の計算が1回で済む（修正前は約5回）。

---

### 問題11：同名クラスのキー衝突で、結合の行が増える（解消）

`Builder` のように同名のクラスが複数あると、キーが衝突し、`v_null_rule` などとの結合で行が増えていた（`dataId` の重複、`ai_input_excluded` の行の増加）。原因は2つあった。

1. **ファイルをまたぐ衝突**：フィールドの `inputKey` に `filePath` が無かった。`v_bound` / `v_field` の `inputKey` を `filePath # className # field # fieldName` にして解消した。
2. **同じファイルの中の衝突**：`LockingVisitors.java` に `Builder` が3つある。AST の `className` は単純名のため、Cleaner の型の索引（`TypeIndex`）で1つに統合されていた。Cleaner の `ClassIdentity` が、同じファイルに同名のクラスがある場合だけ `className` を `Outer.Inner`（例: `ReadWriteLockVisitor.Builder`）に書き換えて解消した。AST の CSV は変えていない。

SQLite のビューの参照関係は変わらない。効果（commons-lang）：

| 出力 | 修正前 | 修正後 |
| --- | --- | --- |
| `ai_input_excluded` | 5,252行（同一キーの重複 2,184） | 3,068行（重複 0） |
| `ai_target` | 4,435行（`targetId` の重複 78） | 4,363行（重複 0） |
| `ai_input` | 5,387行 | 5,387行（一致） |

### 問題12：解析対象外の総称型の型引数が、要素として展開される（保留）

`Supplier<String>` のように、`lang_data_models` に無い総称型の型引数が、コレクションの要素のように展開される（`supplier[]`）。該当は 19 行・18 対象（対象全体の約 0.8%）。型引数が2つ以上だと `dataId` が重複する行もある。 修正案は、型ツリーの型引数の展開を、親がコレクション・セット・マップのときに限ること（`v_type_tree_2`〜`_8` の7本）。当面は、プロンプトで「`ai_input_excluded.csv` に載る親の型引数は要素ではない」と指示する。

---

## 7. 改善案

### 7.1 L4を2段に分ける（実施済み）

L4を、**入力の確定（4a）** と **軸の適用（4b）** に分けた。間に L3（`u_input`）を挟む。

```mermaid
flowchart LR
    L1[L1 全件取得] --> L2[L2 特殊行]
    L2 --> L4a[L4a 入力の確定]
    L4a --> L3[L3 ユニオン]
    L3 --> L4b[L4b 軸の適用]
    L4b --> L6[L6 エクスポート]
    L6 --> L5[L5 検証]
```

| 層 | 含まれるビュー |
| --- | --- |
| L4a | v_config、v_default_bound、v_type、v_method、v_target、v_harness、v_conv、v_arg、v_field、v_type_tree_1〜8、v_collaborator、v_bound、v_null_rule、v_method_context、v_branch、v_case_target、v_oracle_observation、v_oracle_list、v_oracle_judgment、v_oracle_uniform |
| L3 | u_type_tree、u_input（と、検証結果を束ねる u_ng） |
| L4b | v_axis_x、v_axis_y、v_axis_z、v_z_element、u_axis_input、v_axis_input、v_axis_list、v_case_judgment、v_oracle_effective、v_oracle_text、v_data_instruction |

### 7.2 `u_input` に convModel を持たせる（実施済み）

軸系は `v_conv` ではなく `u_input` を参照する。`u_input` は `v_arg` / `v_field` / `u_type_tree` の UNION ALL で、列は結合元の側で揃えている。型の木の行（深さ2以上）だけは、`v_arg` と結合して位置の列を、`v_field` と結合して境界値・null可否の列を補う（値の加工はしない。3.3(b)）。

| 項目 | V1 | 現在 |
| --- | --- | --- |
| DTO展開ノードへの軸適用 | 保証されない | 保証される |
| 層の順序 | 逆転あり | 一方向を維持 |
| `v_conv` の展開回数 | 6 | 500（型ツリーの階層による） |

### 7.3 `v_type_tree` の展開方式（実施済み。方式はV1の提案と異なる）

V1 では再帰CTEを提案したが、実装は**階層ごとのビュー（1〜8）＋ `u_type_tree`** になった。 深さは `dto_expand_depth` で制御する。循環の検出は未実装である（第5章 5.3）。

### 7.4 検証用スナップショットの位置づけ（実施済み）

`test_spec_validation_candidates`（対象単位）/ `_inputs`（入力単位）/ `_targets` を「エクスポート時点の候補・対象を固定したもの」と定義し、 `ng_*` と `v_case_target`（データ指示の TARGET の判定）はこれを参照する。`exportAiInput.sh` が、AI 入力の出力と同時に固定する。 V5 で、観測対象の候補（`test_spec_validation_oracle_candidates`。`ex_oracle_candidate` から投入）も同じ位置づけで加わり、`ng_oracle_candidate` が参照する。 関係が許されるかどうかはメソッドに依存せずマスタだけで決まるため、スナップショットは (対象, 観測対象) の単位で持ち、関係は組み合わせのマスタ（`oobsrel`）で検査する。

```mermaid
flowchart LR
    ex[ex_mirror_candidate] -->|エクスポート時に INSERT| snapi[(test_spec_validation_inputs)]
    snapi -->|集約| snap[(test_spec_validation_candidates)]
    snapi --> vct[v_case_target]
    snap --> ngx[ng_x]
    snap --> ngy[ng_y]
    snap --> ngz[ng_z]
    snap --> ngo[ng_y_coverage / ng_z_kind / ng_quota]
    spec[spec_data] --> ngx
    spec --> ngy
    spec --> ngz
```

### 7.5 `u_axis` の扱い（実施済み）

削除した。

### 7.6 軸ごとの候補リスト（案A。実施済み）

X/Y/Z の直積（13,670,169行）を廃止し、軸ごとの候補（329,430行）にした。

- `v_mirror_candidate` / `v_case_no`（直積と CaseNo の事前採番）を廃止し、`v_axis_input` に置き換えた
- `ex_ai_input` は「入力1件＝1行」で、`xCandidateIds/Details`・`yCandidateIds/Details`・`zCandidateIds/Details` を持つ
- CaseNo は AI が採番する。既存 spec と同じ (targetId, X, Y, Z) は既存の CaseNo を維持する（プロンプトで指示）。V5 で、取込時に SQL が F102 の構造で採番する形に変更した（3.1）
- 組み合わせの選択は AI が行い、値は Data Generator が作る

### 7.7 層の役割・二重展開・スナップショットの修正（実施済み）

第6章の問題6〜10 への対応。

| 対象 | 修正 | 問題 |
| --- | --- | --- |
| `v_axis_input` | `u_axis_input`（UNION ALL のみ）と `v_axis_input`（集約）に分け、Z のシードは `v_axis_z` の `seedX` で持つ | 6・9 |
| `ex_ai_input` | 候補リストの連結を `v_axis_list`（L4b）に移し、結合のみにした | 7 |
| `ex_data_instruction` | TARGET の判定を `v_case_target`（L4a）に移し、結合のみにした | 8 |
| `u_x_element` | 廃止した（`u_axis_input` に置き換え） | 9 |
| スナップショット | 入力単位の表 `test_spec_validation_inputs`（`snapi`）を追加し、TARGET の判定と `ng_generator_target` をスナップショット参照にした | 3・10 |

未実施

| 対象 | 改善の方向 | 問題 |
| --- | --- | --- |
| 型ツリー | 循環の検出を追加し、階層ごとの行数の増加を抑える。展開回数（500回）の削減も検討する | 2 |

---

## 8. 改善案を反映した層構成

```mermaid
flowchart TB
    subgraph L1[L1 全件取得 24本]
        direction LR
        l1[sfc / mlc / flc / tlc / olc / x / y / z / lang / xrank / quota / zx / cfg / spec / snapc / snapt / snapi / ovoc / oobsrel / ostub / sorl / snapo / spec_data / tdi]
    end

    subgraph L2[L2 特殊行の抽出 26本]
        direction LR
        l2[r_file / r_class / r_import / r_method / r_struct / r_case / r_catch / r_arg / r_const / r_type / r_enum / r_field / r_param / r_type_def / r_extends / r_implements / r_obj_root / r_obj_child / r_obj_reason / r_x_root / r_y_root / r_z_fixed / r_z_judge / r_ovoc_observation / r_ovoc_relation / r_spec_case]
    end

    subgraph L4a[L4a 入力の確定 27本]
        direction LR
        l4a[v_config / v_default_bound / v_type / v_method / v_target / v_harness / v_conv / v_arg / v_field / v_type_tree_1〜8 / v_collaborator / v_bound / v_null_rule / v_method_context / v_branch / v_case_target / v_oracle_observation / v_oracle_list / v_oracle_judgment / v_oracle_uniform]
    end

    subgraph L3[L3 ユニオン 3本]
        direction LR
        l3[u_type_tree / u_input / u_ng]
    end

    subgraph L4b[L4b 軸の適用・判定の確定 11本]
        direction LR
        l4b[v_axis_x / v_axis_y / v_axis_z / v_z_element / u_axis_input / v_axis_input / v_axis_list / v_case_judgment / v_oracle_effective / v_oracle_text / v_data_instruction]
    end

    subgraph L6[L6 エクスポート 16本]
        direction LR
        l6[ex_target / ex_input / ex_input_tree / ex_collaborator / ex_mirror_candidate / ex_branch / ex_prompt_header / ex_data_instruction / ex_ai_input / ex_excluded_input / ex_container_no_child / ex_oracle_candidate / ex_ai_oracle_input / ex_oracle_override / ex_test_spec_oracle / ex_oracle_uniform]
    end

    subgraph L5[L5 検証 19本]
        direction LR
        l5[ng_required / ng_row / ng_target / ng_x / ng_y / ng_z / ng_case_duplicate / ng_y_coverage / ng_generator_rule / ng_generator_target / ng_z_kind / ng_quota / ng_data_instruction / ng_oracle_format / ng_oracle_vocab / ng_oracle_candidate / ng_oracle_fd / ng_oracle_rule / ng_oracle_conflict]
    end

    L1 --> L2 --> L4a --> L3 --> L4b --> L6 --> L5
```

ビューの合計は 126本（L1 24 ＋ L2 26 ＋ L4a 27 ＋ L3 3 ＋ L4b 11 ＋ L6 16 ＋ L5 19）。 `v_case_judgment` は `u_input`（L3）を参照するため L4b に置く。`v_oracle_effective` / `v_oracle_text` は、その後に置く。`v_data_instruction` も `u_input` を参照するため L4b に置く（末尾）。 `u_ng` から外した `ng_case_no_duplicate`（ファイルは削除の対象。4.1 の注意）は含めていない。 `u_ng` は L3 に数えているが、処理順は L5 の後である（1.2 の補足）。 `u_axis_input` は、L4b の軸系ビューの後に置く。`v_case_target` は `spec_data` / `snapi`（L1）だけを参照するため L4a に置く。

どこからも参照されないビュー（ほかのビュー・SQL・シェルのいずれも使わないもの）

| 層 | ビュー | 補足 |
| --- | --- | --- |
| L1 | `ostub` | コード生成の工程で使うマスタ（3.1） |
| L2 | `r_file` / `r_class` / `r_type` / `r_x_root` | - |
| L2 | `r_const` | 定数参照の解決の根拠を確かめるためのもの（SQL の先頭のコメント） |
| L6 | `ex_input` / `ex_input_tree` | - |
| L6 | `ex_branch` | 判断残タスク3 |
| L5 | `ng_case_no_duplicate` | `u_ng` から外したもの（ファイルは削除の対象） |

---

## 9. 一覧への反映内容

`sqlite_sql_inventory_v2.csv`（`Docs/03_DatabaseDesign/`）への反映状況。この一覧の列は「no・分類・ファイル・入力（参照先）・用途・主な出力」で、status 列・file 列は無い。廃止した行は、用途の先頭に【廃止】と書く。

| 一覧 no | 変更 | 状況 |
| --- | --- | --- |
| 62・63・161 | `snapc` / `snapt` / `snapi`（スナップショットの全件取得）を追加 | 反映済み |
| 77 | `r_type_def` の定義を「DISTINCT による重複排除」に修正 | 反映済み |
| 83・84 | `r_x_leaf` / `r_x_edge` を廃止 | 反映済み |
| 98〜105 | `v_type_tree` を階層ごとのビュー（深さ1〜8）に変更 | 反映済み |
| 109 | `u_type_tree`（深さ1〜8の UNION ALL）を追加 | 反映済み |
| 112 | `v_axis_x_element` を廃止（`v_axis_x` に統合） | 反映済み |
| 113 | `v_axis_y` に根拠（確定／既定値／未解決）と既定の境界値を追加 | 反映済み |
| 116 | `u_x_element` を `u_axis_input`（UNION ALL のみ）に置き換え | 反映済み |
| 117 | `v_mirror_candidate` を `v_axis_input`（軸ごとの候補の集約）に置き換え | 反映済み |
| 118 | `v_case_no` を廃止（CaseNo は AI が採番） | 反映済み |
| 123 | `ex_mirror_candidate` を、軸ごとの候補（縦持ち）の素通しに変更 | 反映済み |
| 126 | `ex_data_instruction` の TARGET の判定を `v_case_target` に移し、結合のみに変更 | 反映済み |
| 127 | `ex_ai_input` を、入力1件＝1行・候補リスト付き（`v_axis_list` の結合のみ）に変更 | 反映済み |
| 28・46・160 | 入力単位のスナップショット表（`test_spec_validation_inputs`）の追加と、投入 SQL の変更 | 反映済み |
| 114 | `v_axis_z` に `seedX`（Z が要求する x_id）を追加 | 反映済み |
| 162・163 | `v_axis_list`（候補リストの連結）と `v_case_target`（ケースの対象の判定）を追加 | 反映済み |
| 130〜133・136・140・141 | `ng_*` の参照先を、`v_axis_*` からスナップショットへ変更 | 反映済み |
| 139 | `ng_bound_unresolved` を廃止（未解決はAIに委ねる） | 反映済み |
| 159 | `v_default_bound`（既定の境界値）を追加 | 反映済み |
| 164・165 | `r_obj_reason`（L2）と `ex_excluded_input`（L6）を追加 | 反映済み（V3） |
| 94・97 | `v_bound` / `v_field` のフィールドの `inputKey` に `filePath` を追加 | 反映済み（V3） |
| 5・9 | `field_level_cleaner` に `isStatic` / `accessModifier`、`object_level_cleaner` に `unresolvedReason` を追加 | 反映済み（V3） |
| 166 | `exportTestSpec.sh` を追加 | 反映済み（V3） |
| 32〜44（ファイル列） | 取込 SQL のファイル名を、実際の `data_tmp_to_*.sql` に修正 | 反映済み（V3） |
| 26 | `test_spec` の主な出力を、実際の25列（CaseNo・targetId・観点ID_X/Y/Z・generatorTarget/Rule ほか）に修正 | 反映済み（V4） |
| 29・90〜92・96・106〜108・119・122・124・130・136・141 | 対象の列名 `targetKey` を、実装の `targetId` に修正 | 反映済み（V4） |
| 31・156〜158 | drop の説明・`resetAll.sh` の実行内容を実装に合わせ、存在しない `drop/drop_legacy.sql` を `drop/drop_legacy_views.sql` に修正 | 反映済み（V4） |
| 142 | `u_ng` が束ねる ng を14本に修正 | 反映済み（V4） |
| 152・154 | `exportAiInput.sh` の呼び出し元を追記し、`generateTestSpecPrompt.sh` を廃止（`packageTestSpecInput.sh` に置き換え） | 反映済み（V4） |
| 160 | `test_spec_validation_inputs` の入力（参照先）を補った | 反映済み（V4） |
| 167・168 | `ex_container_no_child`（L6）と `ng_data_instruction`（L5）を追加 | 反映済み（V4） |
| 169 | `dml_delete/del_test_spec.sql` を追加 | 反映済み（V4） |
| 170〜176 | シェル7本（`createTables` / `createIndexes` / `dropTables` / `dropIndexes` / `importTestSpec` / `packageTestSpecInput` / `selectLanguage`）を追加 | 反映済み（V4） |
| 118・177・178 | 廃止済みでファイルが残っているビュー（`v_case_no` / `v_mirror_candidate` / `u_x_element`）の行を追加（【廃止】） | 反映済み（V4） |
| 26・27・44 | `test_spec` に3列（Observation / Expected / FailureDiscrimination）を追加（28列） | 反映済み（V5） |
| 30・31 | 新しい表のインデックスと drop、`test_spec_validation_inputs` の drop、`idx_snapi_target` の drop を追加 | 反映済み（V5） |
| 45・149 | `projectInfoFiles` → `project_info_files` の投入を追加 | 反映済み（V5） |
| 142 | `u_ng` が束ねる ng を18本に変更（オラクルの5本を追加し、`ng_case_no_duplicate` を外す） | 反映済み（V5） |
| 145・166 | 仕様書の書き出しで、3列を確定値（`ex_test_spec_oracle`）から出す | 反映済み（V5） |
| 148・150・152・155・174・175 | シェルの変更（マスタの取り込み、L4b の固定リスト、スナップショットと `ai_oracle_candidate.csv`、書き換えの記録、28列と分解、マスタ・候補・プロジェクト情報のアーカイブ） | 反映済み（V5） |
| 179〜191 | オラクルの表（マスタ3つと tmp、`test_spec_oracle_line`、観測対象の候補のスナップショット）と、取り込み・分解・スナップショットの SQL を追加 | 反映済み（V5） |
| 192〜213 | オラクル系のビュー22本を追加 | 反映済み（V5） |
| 214 | `select/s_oracle_override.sql` を追加 | 反映済み（V5） |
| 26・27・44 | `test_spec` に CaseNo の部品（`CaseNo_SystemId` と18桁）と要不要を追加し、取込時に SQL が採番する | 反映済み（V5。CaseNo の採番） |
| 45・149・175 | `caseNoSeparator`・`caseNoSerialDigits`・`caseNoStart` を使わなくし、`case_no_rule.md` への差し込みをシステムID だけにする | 反映済み（V5。CaseNo の採番） |
| 135・129 | `ng_case_no_duplicate` を `u_ng` から外し（削除の対象）、`ng_row` から「CaseNo形式不正」を外す | 反映済み（V5。CaseNo の採番） |
| 145・174・190 | 仕様書の書き出し・取込（AI の CaseNo の重複で中止しない）・3列の分解を、SQL が採番した CaseNo に合わせる | 反映済み（V5。CaseNo の採番） |
| 215 | `r_spec_case`（L2。CaseNo の連結）を追加し、CaseNo を使うビュー18本の参照先を `spec` から差し替え | 反映済み（V5。CaseNo の採番） |
| 126・144・150・167・168・216 | データ指示の作り直し：`v_data_instruction`（L4b）を追加し、`ex_data_instruction` を素通しに変更（列名 `CaseNo`、境界値をケースの Y のルートに合わせる、inclusive と小数部の桁数の列を追加）。`ng_data_instruction` / `ex_container_no_child` の `ARRAY` → `SET`、コンテナの Y を `array_length_*` に。`createViews.sh` の L4b の固定リストに追加 | 反映済み（データ指示の作り直し） |
| 153・167・217 | `select/s_container_no_child.sql` を追加し、`exportDataInstruction.sh` が `ex_container_no_child` を `test_data_container_no_child.csv` に出力する | 反映済み（2026-10-04） |
| 142・218〜222 | `ng_oracle_conflict`（L5）、`v_oracle_uniform`（L4a）・`ex_oracle_uniform`（L6）、`s_oracle_uniform.sql`・`s_oracle_guideline.sql` を追加し、`u_ng` に `ng_oracle_conflict` を加える | 反映済み（2026-10-04） |

---

## 10. 判断残タスク

1. **問題2（型ツリーの展開回数）** 階層ごとのビューの形を維持したまま、循環の検出を足すか。 あるいは、再帰CTEに戻して展開回数を抑えるか（V1 の提案）。
2. **`u_axis_input` の位置づけ** L4b の中で `v_` の後に `u_` を置く形（`u_x_element` と同様）でよいか。
3. **`v_branch` / `ex_branch` の扱い**（未決事項1。V1 から変更なし） 依存関係上は孤立しており、`ex_ai_input` に含めるかどうかだけの判断になる。
4. **展開回数をどこまで気にするか** 速度を目的としない方針であるため、展開回数の削減は副次的な効果と位置づけている。 ただし、1文あたりのビュー展開の上限（65,535回）には余裕を持たせたい。現在の最大は約2,800回（`tlc`）で、余裕はある。
5. **表8-4 の規則の置き場所**（V5） プロンプトと `v_case_judgment` の2か所にある。SQL が確定するようになったため、プロンプト側（AI に想定結果の判定をさせるか）は、プロンプトの改定（A6）で扱う。
6. **コード生成の工程のオラクル**（V5 の範囲外） スタブの表と、コード生成の AI が埋める値（観測位置・比較の相手・補助）の表は、コード生成のプロンプトを設計した後に加える。
7. **`u_input` の結合（L3 の特例）** 型の木の行の列を補うための `v_arg`・`v_field` との結合を、なくせるか。修正できるなら修正する。
