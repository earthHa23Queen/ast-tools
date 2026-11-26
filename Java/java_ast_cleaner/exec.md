# 実行方法

```bash
mvn clean package
java -jar target/java-ast-cleaner-1.0.0-with-dependencies.jar ../config.json
```

## 入力

- ASTツールの出力3CSV（`outputDir` 配下）
  - ast_source_file_level.csv
  - ast_method_level.csv
  - ast_field_level.csv
- `langDataModelsCsv`（型 → convModel の対応表）
- `annotationConfigJson`（アノテーション → スロットの対応表。未指定時は config.json と同じ場所の `annotation_config.json`）

## 出力

出力先には以下の5ファイルを生成する。SQLiteはこの5種類だけを取り込む。

| ファイル | 内容 |
|---|---|
| source_file_level_cleaner.csv | importList を1要素1行に展開 |
| method_level_cleaner.csv | 構造行のトリミング、修飾子の語彙ごとの列、arg列の展開（rowType = BASE / ITEM / SLOT） |
| field_level_cleaner.csv | フィールドと引数の値。アノテーションをスロット化し、境界値を上書き |
| type_level_cleaner.csv | 型単位。完全修飾名・型の種別・継承関係 |
| object_level_cleaner.csv | 型の式を木に展開 |

旧版の7CSV（importlist_data / enum_data / args_data / field_data / dto_data / return_data / object_data）は廃止した。

## config.json への追記

```json
{
  "annotationConfigJson": "./Java/java_ast_cleaner/annotation_config.json"
}
```

未指定の場合は、config.json と同じディレクトリの `annotation_config.json` を読む。
ファイルが存在しない場合は、スロット化を行わずに処理を続行する（警告を標準エラーへ出力）。
