#!/usr/bin/env bash
# ============================================================
# importTestSpec.sh
#
# AI が生成したテスト仕様書（test_spec.csv）を SQLite へ取り込み、検証まで行う。
#
# 入力
#   SQLite/results/test_spec.csv   … AI の出力をこの名前で置く
#
# 処理
#   1. ファイルの確認、BOM と CR の除去
#   2. ヘッダ行（28列）の完全一致の確認
#   3. スナップショットの確認（packageTestSpecInput.sh で固定したもの）
#   4. test_spec の全件入れ替え（初回生成のみを前提とする）
#   5. 本体への移送と CaseNo の採番（AI の CaseNo は廃止し、検査しない）、
#      オラクルの3列（Observation / Expected / FailureDiscrimination）の
#      1行ずつへの分解（test_spec_oracle_line）、
#      CaseNo を連結した形での投入（test_spec_data）、
#      テストデータ指示の投入（test_data_instruction）
#   6. refreshValidation.sh による検証
#
# 注意
#   スナップショットは作り直さない（AI が見た候補と、検証が使う候補を一致させるため）。
#   packageTestSpecInput.sh / exportAiInput.sh を、この処理の前に再実行してはいけない。
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
RESULT_DIR="${SQLITE_DIR}/results"

INPUT_FILE="${RESULT_DIR}/test_spec.csv"
WORK_FILE="${RESULT_DIR}/test_spec_import_work.csv"
SQL_FILE="${DML_INSERT_DIR}/data_tmp_to_test_spec.sql"
ORACLE_SQL_FILE="${DML_INSERT_DIR}/data_spec_to_test_spec_oracle.sql"
SPEC_DATA_SQL_FILE="${DML_INSERT_DIR}/data_spec_to_test_spec_data.sql"
DATA_INSTRUCTION_SQL_FILE="${DML_INSERT_DIR}/data_view_to_test_data_instruction.sql"

TMP_TABLE="test_spec_tmp"
TABLE="test_spec"

EXPECTED_HEADER='CaseNo,targetId,大分類,中分類,小分類,観点ID_X,観点ID_Y,観点ID_Z,ケース内容,操作手順,確認内容,確認手順,想定結果,想定結果判断基準・判断手順,Observation,Expected,FailureDiscrimination,generatorTarget,generatorRule,予定日,実施日,実施者,実施結果,再実施要否,再実施判断日,再実施判断担当者,再実施テスト仕様書ファイル名ないしファイルパス,備考'

START_EPOCH="$(date +%s)"

echo "================================="
echo "Import Test Specification 開始"
echo "================================="

# ------------------------------------------------------------
# 1. ファイルの確認と正規化
# ------------------------------------------------------------
echo "取り込みファイル: ${INPUT_FILE}"

if [ ! -s "${INPUT_FILE}" ]; then
    echo "ERROR: テスト仕様書がありません（または空です）: ${INPUT_FILE}"
    echo "AI が出力した test_spec.csv を ${RESULT_DIR} に置いてください。"
    exit 1
fi

sed -e '1s/^\xEF\xBB\xBF//' -e 's/\r$//' "${INPUT_FILE}" > "${WORK_FILE}"

# ------------------------------------------------------------
# 2. ヘッダ行の確認
#    列がずれたまま取り込むと、全行が不正になるため中止する。
# ------------------------------------------------------------
actual_header="$(head -n 1 "${WORK_FILE}")"

if [ "${actual_header}" != "${EXPECTED_HEADER}" ]; then
    echo "ERROR: ヘッダ行がテスト仕様書フォーマット（28列）と一致しません。"
    echo "期待: ${EXPECTED_HEADER}"
    echo "実際: ${actual_header}"
    rm -f "${WORK_FILE}"
    exit 1
fi

echo "ヘッダ行: 一致"

# ------------------------------------------------------------
# 3. スナップショットの確認
# ------------------------------------------------------------
snapshot_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM test_spec_validation_targets;" | sed 's/\r$//')"
echo "スナップショットの対象数: ${snapshot_count}"

if [ "${snapshot_count}" = "0" ] || [ -z "${snapshot_count}" ]; then
    echo "ERROR: スナップショットが空です。packageTestSpecInput.sh でアーカイブを作成してから生成してください。"
    rm -f "${WORK_FILE}"
    exit 1
fi

# ------------------------------------------------------------
# 4. 一時表への取り込み（本体と一時表は全件入れ替え）
# ------------------------------------------------------------
if command -v cygpath > /dev/null 2>&1; then
    work_file_import="$(cygpath -m "${WORK_FILE}")"
else
    work_file_import="${WORK_FILE}"
fi

sqlite3 "${DB_FILE}" "DELETE FROM \"${TMP_TABLE}\"; DELETE FROM \"${TABLE}\"; DELETE FROM test_spec_oracle_line;"

echo "Import先テーブル: ${TMP_TABLE}"

sqlite3 "${DB_FILE}" \
    ".mode csv" \
    ".import --skip 1 \"${work_file_import}\" \"${TMP_TABLE}\""

import_result=$?

rm -f "${WORK_FILE}"

if [ "${import_result}" -ne 0 ]; then
    echo "ERROR: 一時表への取り込みに失敗しました。列数の不一致などを確認してください。"
    sqlite3 "${DB_FILE}" "DELETE FROM \"${TMP_TABLE}\";"
    exit 1
fi

tmp_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM \"${TMP_TABLE}\";" | sed 's/\r$//')"
echo "一時表の件数: ${tmp_count}"

# ------------------------------------------------------------
# 5. 本体への移送と CaseNo の採番
#    テスト仕様書生成 AI が付けた CaseNo は廃止し、検査もしない（重複していても取り込む）。
#    CaseNo は data_tmp_to_test_spec.sql が採番する（Docs/10_DataMaster/case_no_rule.md）。
# ------------------------------------------------------------
echo "実行SQLファイル: ${SQL_FILE}"

sqlite3 "${DB_FILE}" < "${SQL_FILE}"
insert_result=$?

sqlite3 "${DB_FILE}" "DELETE FROM \"${TMP_TABLE}\";"

if [ "${insert_result}" -ne 0 ]; then
    echo "ERROR: 本体への移送に失敗しました: ${SQL_FILE}"
    exit 1
fi

spec_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM \"${TABLE}\";" | sed 's/\r$//')"
echo "取り込み件数: ${spec_count}"

# オラクルの3列を、1行ずつに分解する（test_spec_oracle_line を全件入れ替え）。
# 分解できない行も parseOk = 0 で残り、検証（ng_oracle_format）で検出される。
echo "実行SQLファイル: ${ORACLE_SQL_FILE}"

sqlite3 "${DB_FILE}" < "${ORACLE_SQL_FILE}"
oracle_result=$?

if [ "${oracle_result}" -ne 0 ]; then
    echo "ERROR: オラクルの3列の分解に失敗しました: ${ORACLE_SQL_FILE}"
    exit 1
fi

oracle_line_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) || '行（分解できない行 ' || COALESCE(SUM(parseOk = 0), 0) || '行）' FROM test_spec_oracle_line;" | sed 's/\r$//')"
echo "オラクルの3列の分解: ${oracle_line_count}"

# CaseNo を連結したテスト仕様書（r_spec_case）を、test_spec_data へ投入する（全件入れ替え）。
echo "実行SQLファイル: ${SPEC_DATA_SQL_FILE}"

sqlite3 "${DB_FILE}" < "${SPEC_DATA_SQL_FILE}"
spec_data_result=$?

if [ "${spec_data_result}" -ne 0 ]; then
    echo "ERROR: test_spec_data への投入に失敗しました: ${SPEC_DATA_SQL_FILE}"
    exit 1
fi

spec_data_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM test_spec_data;" | sed 's/\r$//')"
echo "test_spec_data の件数: ${spec_data_count}"

# テストデータ指示（v_data_instruction）を、test_data_instruction へ投入する（全件入れ替え）。
# v_data_instruction は spec_data を参照するため、test_spec_data の投入の後に行う。
echo "実行SQLファイル: ${DATA_INSTRUCTION_SQL_FILE}"

sqlite3 "${DB_FILE}" < "${DATA_INSTRUCTION_SQL_FILE}"
data_instruction_result=$?

if [ "${data_instruction_result}" -ne 0 ]; then
    echo "ERROR: test_data_instruction への投入に失敗しました: ${DATA_INSTRUCTION_SQL_FILE}"
    exit 1
fi

data_instruction_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM test_data_instruction;" | sed 's/\r$//')"
echo "test_data_instruction の件数: ${data_instruction_count}"

echo "================================="
echo "Import Test Specification 完了"
ELAPSED=$(($(date +%s) - START_EPOCH))
echo "$((ELAPSED / 60))min $((ELAPSED % 60))secで完了しました"
echo "================================="

# ------------------------------------------------------------
# 6. 検証
# ------------------------------------------------------------
bash "${SCRIPT_DIR}/refreshValidation.sh"
