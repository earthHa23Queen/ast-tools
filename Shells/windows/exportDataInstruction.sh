#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
SELECT_DIR="${SQLITE_DIR}/select"
RESULT_DIR="${SQLITE_DIR}/results"

mkdir -p "${RESULT_DIR}"

SQL_FILE="${SELECT_DIR}/s_data_instruction.sql"
OUTPUT_FILE="${RESULT_DIR}/test_data_instruction.csv"

# 要素の子行を出力しないコンテナの一覧（要素は生成するコードが作る）
NO_CHILD_SQL_FILE="${SELECT_DIR}/s_container_no_child.sql"
NO_CHILD_OUTPUT_FILE="${RESULT_DIR}/test_data_container_no_child.csv"

START_EPOCH="$(date +%s)"

echo "================================="
echo "Export JUnit Data Instruction 開始"
echo "================================="

# テスト仕様書（spec）が取り込み済みであること。
# spec が空だと、出力は見出しだけになる。
spec_count="$(sqlite3 "${DB_FILE}" "SELECT COUNT(*) FROM test_spec;")"
echo "テスト仕様書の件数: ${spec_count}"

if [ "${spec_count}" = "0" ]; then
    echo "WARNING: test_spec が空です。テスト仕様書を取り込んでから実行してください。"
fi

echo "実行SQLファイル: ${SQL_FILE}"
echo "出力CSVファイル: ${OUTPUT_FILE}"

sqlite3 -header -csv "${DB_FILE}" < "${SQL_FILE}" > "${OUTPUT_FILE}"
result=$?

if [ "${result}" -eq 0 ]; then
    sed -i 's/\r$//' "${OUTPUT_FILE}"
    echo "完了: ${OUTPUT_FILE}"
else
    echo "ERROR: ${OUTPUT_FILE}"
fi

echo "実行SQLファイル: ${NO_CHILD_SQL_FILE}"
echo "出力CSVファイル: ${NO_CHILD_OUTPUT_FILE}"

sqlite3 -header -csv "${DB_FILE}" < "${NO_CHILD_SQL_FILE}" > "${NO_CHILD_OUTPUT_FILE}"
no_child_result=$?

if [ "${no_child_result}" -eq 0 ]; then
    sed -i 's/\r$//' "${NO_CHILD_OUTPUT_FILE}"
    no_child_count="$(awk 'NR > 1' "${NO_CHILD_OUTPUT_FILE}" | wc -l | tr -d ' ')"
    echo "完了: ${NO_CHILD_OUTPUT_FILE}（${no_child_count}件）"
else
    echo "ERROR: ${NO_CHILD_OUTPUT_FILE}"
fi

echo "================================="
echo "Export JUnit Data Instruction 完了"
ELAPSED=$(($(date +%s) - START_EPOCH))
echo "$((ELAPSED / 60))min $((ELAPSED % 60))secで完了しました"
echo "================================="
