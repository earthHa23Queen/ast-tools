#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
SELECT_DIR="${SQLITE_DIR}/select"
RESULT_DIR="${SQLITE_DIR}/results"

mkdir -p "${RESULT_DIR}"

SQL_FILE="${SELECT_DIR}/s_test_spec.sql"
# 出力名は test_spec_validation.csv とする。
#   ・test_spec.csv は、AI が出力したテスト仕様書（importTestSpec.sh の入力）の名前であり、重ならないようにする
#   ・JUnit 用の入力パッケージ作成は、この名前（検証済みのテスト仕様書）を読む
OUTPUT_FILE="${RESULT_DIR}/test_spec_validation.csv"

START_EPOCH="$(date +%s)"

echo "================================="
echo "Export Test Specification 開始"
echo "================================="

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

echo "================================="
echo "Export Test Specification 完了"
ELAPSED=$(($(date +%s) - START_EPOCH))
echo "$((ELAPSED / 60))min $((ELAPSED % 60))secで完了しました"
echo "================================="
