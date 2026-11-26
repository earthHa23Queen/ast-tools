#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"

source "${SCRIPT_DIR}/selectLanguage.sh"

selectLanguage

CLEANER_RESULT_DIR="${REPOSITORY_ROOT}/${SELECTED_TARGET_DIRECTORY}/results"

echo "================================="
echo "Import Cleaner 開始"
echo "================================="

# CSV を一時表（_tmp）へ取り込み、本体テーブルへ移送する。
# 一時表は全列 TEXT。取り込みのたびに、移送前の本体テーブルの内容を消す。
import_csv() {
    csv_name="$1"
    tmp_table="$2"
    table="$3"
    sql_name="$4"

    csv_file="${CLEANER_RESULT_DIR}/${csv_name}"
    sql_file="${DML_INSERT_DIR}/${sql_name}"

    echo "対象CSVファイル: ${csv_file}"

    if [ ! -f "${csv_file}" ]; then
        echo "CSVファイルなし: ${csv_file}"
        echo "ImportとINSERTを行いません。"
        echo "---------------------------------"
        return
    fi

    if command -v cygpath > /dev/null 2>&1; then
        csv_file_import="$(cygpath -m "${csv_file}")"
    else
        csv_file_import="${csv_file}"
    fi

    echo "Import先テーブル: ${tmp_table}"

    sqlite3 "${DB_FILE}" "DELETE FROM \"${tmp_table}\"; DELETE FROM \"${table}\";"

    sqlite3 "${DB_FILE}" \
        ".mode csv" \
        ".import --skip 1 \"${csv_file_import}\" \"${tmp_table}\""

    import_result=$?

    if [ "${import_result}" -eq 0 ]; then
        echo "Import完了: ${csv_file}"
    else
        echo "Import ERROR: ${csv_file}"
    fi

    echo "実行SQLファイル: ${sql_file}"

    sqlite3 "${DB_FILE}" < "${sql_file}"
    insert_result=$?

    if [ "${insert_result}" -eq 0 ]; then
        echo "INSERT完了: ${sql_file}"
    else
        echo "INSERT ERROR: ${sql_file}"
    fi

    sqlite3 "${DB_FILE}" "DELETE FROM \"${tmp_table}\";"

    echo "---------------------------------"
}

import_csv \
    "source_file_level_cleaner.csv" \
    "source_file_level_cleaner_tmp" \
    "source_file_level_cleaner" \
    "data_tmp_to_source_file_level_cleaner.sql"

import_csv \
    "method_level_cleaner.csv" \
    "method_level_cleaner_tmp" \
    "method_level_cleaner" \
    "data_tmp_to_method_level_cleaner.sql"

import_csv \
    "field_level_cleaner.csv" \
    "field_level_cleaner_tmp" \
    "field_level_cleaner" \
    "data_tmp_to_field_level_cleaner.sql"

import_csv \
    "type_level_cleaner.csv" \
    "type_level_cleaner_tmp" \
    "type_level_cleaner" \
    "data_tmp_to_type_level_cleaner.sql"

import_csv \
    "object_level_cleaner.csv" \
    "object_level_cleaner_tmp" \
    "object_level_cleaner" \
    "data_tmp_to_object_level_cleaner.sql"

echo "================================="
echo "Import Cleaner 完了"
echo "================================="
