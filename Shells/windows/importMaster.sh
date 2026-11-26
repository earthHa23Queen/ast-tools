#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
MASTER_DIR="${REPOSITORY_ROOT}/Docs/10_DataMaster"

echo "================================="
echo "Import Master 開始"
echo "================================="

# カタログ・マスタの CSV を一時表（_tmp）へ取り込み、本体テーブルへ移送する。
import_csv() {
    csv_name="$1"
    tmp_table="$2"
    table="$3"
    sql_name="$4"

    csv_file="${MASTER_DIR}/${csv_name}"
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

# 言語のデータモデル
import_csv \
    "lang_data_models.csv" \
    "lang_data_models_tmp" \
    "lang_data_models" \
    "data_tmp_to_lang_data_models.sql"

# 鏡の原理カタログ（X / Y / Z）
import_csv \
    "mirror_x_axis.csv" \
    "mirror_x_axis_tmp" \
    "mirror_x_axis" \
    "data_tmp_to_mirror_x_axis.sql"

import_csv \
    "mirror_y_axis.csv" \
    "mirror_y_axis_tmp" \
    "mirror_y_axis" \
    "data_tmp_to_mirror_y_axis.sql"

import_csv \
    "mirror_z_axis.csv" \
    "mirror_z_axis_tmp" \
    "mirror_z_axis" \
    "data_tmp_to_mirror_z_axis.sql"

# 新規マスタ（絞り込みと Z→X の対応）
import_csv \
    "x_axis_rank.csv" \
    "x_axis_rank_tmp" \
    "x_axis_rank" \
    "data_tmp_to_x_axis_rank.sql"

import_csv \
    "quality_level_quota.csv" \
    "quality_level_quota_tmp" \
    "quality_level_quota" \
    "data_tmp_to_quality_level_quota.sql"

import_csv \
    "z_x_element.csv" \
    "z_x_element_tmp" \
    "z_x_element" \
    "data_tmp_to_z_x_element.sql"

# オラクルのマスタ（語彙・観測対象×関係の組み合わせ・スタブの生成パターン）
import_csv \
    "oracle_vocabulary.csv" \
    "oracle_vocabulary_tmp" \
    "oracle_vocabulary" \
    "data_tmp_to_oracle_vocabulary.sql"

import_csv \
    "oracle_observation_relation.csv" \
    "oracle_observation_relation_tmp" \
    "oracle_observation_relation" \
    "data_tmp_to_oracle_observation_relation.sql"

import_csv \
    "oracle_stub_pattern.csv" \
    "oracle_stub_pattern_tmp" \
    "oracle_stub_pattern" \
    "data_tmp_to_oracle_stub_pattern.sql"

echo "================================="
echo "Import Master 完了"
echo "================================="
