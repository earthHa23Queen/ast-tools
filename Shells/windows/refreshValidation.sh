#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
DML_INSERT_DIR="${SQLITE_DIR}/dml_insert"
SELECT_DIR="${SQLITE_DIR}/select"
RESULT_DIR="${SQLITE_DIR}/results"

mkdir -p "${RESULT_DIR}"

SQL_FILE="${SELECT_DIR}/s_validation.sql"
OUTPUT_FILE="${RESULT_DIR}/test_spec_validation_ng.csv"

OVERRIDE_SQL_FILE="${SELECT_DIR}/s_oracle_override.sql"
OVERRIDE_OUTPUT_FILE="${RESULT_DIR}/test_spec_oracle_override.csv"

UNIFORM_SQL_FILE="${SELECT_DIR}/s_oracle_uniform.sql"
UNIFORM_OUTPUT_FILE="${RESULT_DIR}/test_spec_oracle_uniform.csv"

GUIDELINE_SQL_FILE="${SELECT_DIR}/s_oracle_guideline.sql"

START_EPOCH="$(date +%s)"

echo "==============================================================="
echo "Refresh Validation 開始"
echo "この処理は数分かかる場合があります"
echo "※ 30分以上かかる場合はDBのテーブルが肥大している可能性があります"
echo "※ もしくは、CSVの肥大やCSV生成の失敗が考えられますので、"
echo "   再生成や再importをお勧めします"
echo "==============================================================="

# 検証は、exportAiInput.sh が固定したスナップショット
# （test_spec_validation_candidates / _targets / _oracle_candidates）と照合する。
# ここでスナップショットを作り直してはいけない
# （AI が見た候補と、検証が使う候補がずれるため）。
snapshot_count="$(sqlite3 "${DB_FILE}" "SELECT COUNT(*) FROM test_spec_validation_targets;")"
echo "スナップショットの対象数: ${snapshot_count}"

if [ "${snapshot_count}" = "0" ]; then
    echo "WARNING: スナップショットが空です。exportAiInput.sh を先に実行してください。"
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

echo "---------------------------------"
echo "検証結果（検証の種類ごとの件数）"
echo "---------------------------------"

# 件数は、出力した CSV の1列目（ngName）を数える（u_ng を再計算しないため）。
summary="$(awk -F',' 'NR > 1 { count[$1]++ } END { for (k in count) print k ": " count[k] }' "${OUTPUT_FILE}" | sort)"

if [ -z "${summary}" ]; then
    echo "問題なし"
else
    echo "${summary}"
fi

# ------------------------------------------------------------
# オラクルの書き換えの記録
#   SQL が確定した値と AI が書いた値の食い違い（置換 / 追加 / 除外）。
#   ng ではない。エビデンスとして残す。
# ------------------------------------------------------------
echo "---------------------------------"
echo "オラクルの書き換えの記録"
echo "---------------------------------"
echo "実行SQLファイル: ${OVERRIDE_SQL_FILE}"
echo "出力CSVファイル: ${OVERRIDE_OUTPUT_FILE}"

sqlite3 -header -csv "${DB_FILE}" < "${OVERRIDE_SQL_FILE}" > "${OVERRIDE_OUTPUT_FILE}"
result=$?

if [ "${result}" -eq 0 ]; then
    sed -i 's/\r$//' "${OVERRIDE_OUTPUT_FILE}"
    echo "完了: ${OVERRIDE_OUTPUT_FILE}"
else
    echo "ERROR: ${OVERRIDE_OUTPUT_FILE}"
fi

# 件数は、出力した CSV の4列目（changeKind）を数える（ex_oracle_override を再計算しないため）。
# targetId にカンマが入り得るため、引用符で囲まれた値を1列として読む（FPAT）。
override_summary="$(awk 'BEGIN { FPAT = "([^,]*)|(\"([^\"]|\"\")*\")" } NR > 1 { count[$4]++ } END { for (k in count) print k ": " count[k] }' "${OVERRIDE_OUTPUT_FILE}" | sort)"

if [ -z "${override_summary}" ]; then
    echo "書き換えなし"
else
    echo "${override_summary}"
fi

# ------------------------------------------------------------
# オラクルの判定の偏り（ng ではない。仕様書を作り直すかの判断材料）
#   ・入力条件の違いが結果に現れやすい組で、判定が同じもの（test_spec_oracle_uniform.csv）
#   ・目安の判定だけのケースの件数（spec_data の表を数えるだけ）
# ------------------------------------------------------------
echo "---------------------------------"
echo "オラクルの判定の偏り"
echo "---------------------------------"
echo "実行SQLファイル: ${UNIFORM_SQL_FILE}"
echo "出力CSVファイル: ${UNIFORM_OUTPUT_FILE}"

sqlite3 -header -csv "${DB_FILE}" < "${UNIFORM_SQL_FILE}" > "${UNIFORM_OUTPUT_FILE}"
result=$?

if [ "${result}" -eq 0 ]; then
    sed -i 's/\r$//' "${UNIFORM_OUTPUT_FILE}"
    echo "完了: ${UNIFORM_OUTPUT_FILE}"
else
    echo "ERROR: ${UNIFORM_OUTPUT_FILE}"
fi

# 件数は、出力した CSV の1列目（pairKind）を数える。
uniform_summary="$(awk -F',' 'NR > 1 { count[$1]++ } END { for (k in count) print "判定が同じ組 " k ": " count[k] }' "${UNIFORM_OUTPUT_FILE}" | sort)"

if [ -z "${uniform_summary}" ]; then
    echo "判定が同じ組: なし"
else
    echo "${uniform_summary}"
fi

guideline_result="$(sqlite3 -csv -noheader "${DB_FILE}" < "${GUIDELINE_SQL_FILE}" | sed 's/\r$//')"
guideline_only="$(echo "${guideline_result}" | cut -d',' -f1)"
guideline_total="$(echo "${guideline_result}" | cut -d',' -f2)"

if [ -n "${guideline_total}" ] && [ "${guideline_total}" -gt 0 ] 2>/dev/null; then
    echo "目安の判定だけのケース: ${guideline_only} / ${guideline_total}件（$((guideline_only * 100 / guideline_total))%）"
else
    echo "目安の判定だけのケース: 集計できません（テスト仕様書が空）"
fi

echo "================================="
echo "Refresh Validation 完了"
ELAPSED=$(($(date +%s) - START_EPOCH))
echo "$((ELAPSED / 60))min $((ELAPSED % 60))secで完了しました"
echo "================================="
