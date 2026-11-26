#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
SELECT_DIR="${SQLITE_DIR}/select"
RESULT_DIR="${SQLITE_DIR}/results"

mkdir -p "${RESULT_DIR}"

echo "================================="
echo "Export AI Input 開始"
echo "================================="

# 1. 候補・対象のスナップショットを固定する。
#    AI に渡す内容と、後で検証に使う内容を一致させるため、
#    AI 入力の出力と必ず同時に行う。
#    テスト仕様書を取り込んだ後で、この処理だけを単独で再実行してはいけない。
#    順は、対象 → 候補（X/Y/Z）→ 観測対象の候補（オラクル）。
run_sql() {
    sql_file="$1"

    echo "実行SQLファイル: ${sql_file}"

    sqlite3 "${DB_FILE}" < "${sql_file}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        echo "完了: ${sql_file}"
    else
        echo "ERROR: ${sql_file}"
        exit 1
    fi

    echo "---------------------------------"
}

run_sql "${DML_INSERT_DIR}/snapshot_validation_targets.sql"
run_sql "${DML_INSERT_DIR}/snapshot_validation_candidates.sql"
run_sql "${DML_INSERT_DIR}/snapshot_validation_oracle_candidates.sql"

# 2. AI 入力を CSV に出力する。
export_sql_file() {
    sql_file="$1"
    output_file="$2"

    echo "実行SQLファイル: ${sql_file}"
    echo "出力CSVファイル: ${output_file}"

    sqlite3 -header -csv "${DB_FILE}" < "${sql_file}" > "${output_file}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        sed -i 's/\r$//' "${output_file}"
        echo "完了: ${output_file}"
    else
        echo "ERROR: ${output_file}"
    fi

    echo "---------------------------------"
}

export_view() {
    view_name="$1"
    output_file="$2"

    echo "出力元View: ${view_name}"
    echo "出力CSVファイル: ${output_file}"

    sqlite3 -header -csv "${DB_FILE}" "SELECT * FROM ${view_name};" > "${output_file}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        sed -i 's/\r$//' "${output_file}"
        echo "完了: ${output_file}"
    else
        echo "ERROR: ${output_file}"
    fi

    echo "---------------------------------"
}

# 候補1件を1行とする入力（対象・入力・X/Y/Z の候補を結合済み）
export_sql_file "${SELECT_DIR}/s_ai_input.sql" "${RESULT_DIR}/ai_input.csv"

# ai_input.csv に含めない、対象ごとの情報
#   ex_target       … role・import・組み立て方
#   ex_collaborator … 依存先（モック対象）
export_view "ex_target"       "${RESULT_DIR}/ai_target.csv"
export_view "ex_collaborator" "${RESULT_DIR}/ai_collaborator.csv"

# 生成できない入力（型を確定できなかった引数・型ツリーのノード）
#   ai_input.csv には載らないため、理由付きで別に出す
export_view "ex_excluded_input" "${RESULT_DIR}/ai_input_excluded.csv"

# 対象ごとの観測対象の候補（オラクルの観点。対象1件 = 1行）
#   スナップショット（test_spec_validation_oracle_candidates）と同じ候補から作る
export_view "ex_ai_oracle_input" "${RESULT_DIR}/ai_oracle_candidate.csv"

# Cleaner の5表（ソースの構造。オラクルの判断の参考資料）
#   SQLite が取り込んだ内容そのものを渡すため、全件を取得する L1 のビューをそのまま出す
#   （AI が見る内容と、SQLite が候補・判定に使った内容を一致させる）。
#   ファイル名は Cleaner の出力と同じにする。
AST_RESULT_DIR="${RESULT_DIR}/ai_ast"
mkdir -p "${AST_RESULT_DIR}"

export_view "sfc" "${AST_RESULT_DIR}/source_file_level_cleaner.csv"
export_view "mlc" "${AST_RESULT_DIR}/method_level_cleaner.csv"
export_view "flc" "${AST_RESULT_DIR}/field_level_cleaner.csv"
export_view "tlc" "${AST_RESULT_DIR}/type_level_cleaner.csv"
export_view "olc" "${AST_RESULT_DIR}/object_level_cleaner.csv"

echo "================================="
echo "Export AI Input 完了"
echo "================================="
