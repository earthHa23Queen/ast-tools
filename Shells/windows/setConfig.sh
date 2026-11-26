#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
SQL_FILE="${DML_INSERT_DIR}/set_ast_db_config.sql"

source "${SCRIPT_DIR}/selectLanguage.sh"

selectLanguage

CONFIG_FILE="${REPOSITORY_ROOT}/${SELECTED_TARGET_DIRECTORY}/config.json"

echo "================================="
echo "Set Config 開始"
echo "================================="

echo "設定ファイル: ${CONFIG_FILE}"

if [ ! -f "${CONFIG_FILE}" ]; then
    echo "ERROR: 設定ファイルがありません: ${CONFIG_FILE}"
    exit 1
fi

if command -v cygpath > /dev/null 2>&1; then
    CONFIG_FILE_READ="$(cygpath -m "${CONFIG_FILE}")"
else
    CONFIG_FILE_READ="${CONFIG_FILE}"
fi

# sqlite3 の ".read" は、引数の一部として渡したパスを Git Bash が変換しないため、
# Windows 形式（C:/...）へ自分で変換して渡す。
if command -v cygpath > /dev/null 2>&1; then
    SQL_FILE_READ="$(cygpath -m "${SQL_FILE}")"
else
    SQL_FILE_READ="${SQL_FILE}"
fi

# config.json のキーを、SQL のリテラルとして取り出す。
#   文字列 → 'java'   数値 → 4   キーなし → NULL
# JSON の解析は sqlite3 の json_extract で行う（jq などの追加ツールは不要）。
config_literal() {
    key="$1"
    sqlite3 :memory: "SELECT quote(json_extract(CAST(readfile('${CONFIG_FILE_READ}') AS TEXT), '\$.${key}'));"
}

quality_level="$(config_literal qualityLevel)"
target_language="$(config_literal language)"
dto_expand_depth="$(config_literal dtoExpandDepth)"
# caseNoPrefix は CaseNo のシステムID。CaseNo の形式は固定（Docs/10_DataMaster/case_no_rule.md）で、
# テスト仕様書の取込時に SQL が採番するため、caseNoSeparator / caseNoSerialDigits / caseNoStart は使わない。
case_no_prefix="$(config_literal caseNoPrefix)"
file_volume_min="$(config_literal fileVolumeMin)"
file_volume_max="$(config_literal fileVolumeMax)"

# projectInfoFiles（AI に渡すプロジェクト情報のファイルの絶対パスの配列。README を含む）は、
# JSON の配列の文字列として取り出す。パスに空白や引用符を含みうるため、
# ".parameter set" の引数を壊さないよう、16進のリテラル（x'...'）で渡し、
# set_ast_db_config.sql の側で文字列に戻す。キーなし → NULL（未指定は空の配列になる）。
project_info_files="$(sqlite3 :memory: "SELECT COALESCE('x''' || hex(json_extract(CAST(readfile('${CONFIG_FILE_READ}') AS TEXT), '\$.projectInfoFiles')) || '''', 'NULL');")"
project_info_files_text="$(sqlite3 :memory: "SELECT COALESCE(json_extract(CAST(readfile('${CONFIG_FILE_READ}') AS TEXT), '\$.projectInfoFiles'), 'NULL');")"

echo "qualityLevel     : ${quality_level}"
echo "language         : ${target_language}"
echo "dtoExpandDepth   : ${dto_expand_depth}（NULL のときは 8）"
echo "caseNoPrefix     : ${case_no_prefix}（CaseNo のシステムID。NULL のときは TEMP）"
echo "fileVolumeMin    : ${file_volume_min}（NULL のときは 1）"
echo "fileVolumeMax    : ${file_volume_max}（NULL のときは 102400 = 100KB）"
echo "projectInfoFiles : ${project_info_files_text}（NULL のときは空。packageTestSpecInput.sh が警告を表示する）"

# qualityLevel と language は必須。無いままでは候補の絞り込みができない。
if [ "${quality_level}" = "NULL" ] || [ "${target_language}" = "NULL" ]; then
    echo "ERROR: config.json に qualityLevel と language が必要です。"
    exit 1
fi

sqlite3 "${DB_FILE}" \
    ".parameter init" \
    ".parameter set :quality_level ${quality_level}" \
    ".parameter set :target_language ${target_language}" \
    ".parameter set :dto_expand_depth ${dto_expand_depth}" \
    ".parameter set :case_no_prefix ${case_no_prefix}" \
    ".parameter set :file_volume_min ${file_volume_min}" \
    ".parameter set :file_volume_max ${file_volume_max}" \
    ".parameter set :project_info_files ${project_info_files}" \
    ".read \"${SQL_FILE_READ}\""

result=$?

if [ "${result}" -eq 0 ]; then
    echo "完了: ${SQL_FILE}"
else
    echo "ERROR: ${SQL_FILE}"
fi

echo "================================="
echo "Set Config 完了"
echo "================================="
