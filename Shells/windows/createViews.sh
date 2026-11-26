#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
VIEW_DIR="${SQLITE_DIR}/view"

echo "================================="
echo "Create Views 開始"
echo "================================="

# 層の順（下から上へ）に作る。
# SQLite は CREATE VIEW の時点では参照先の存在を確認しないため、
# 順序が崩れてもエラーにはならないが、依存の向きを崩さないために守る。
#   L1  全件取得   接頭辞なし（sfc / mlc / flc / tlc / olc / x / y / z / lang ...）
#   L2  特殊行抽出 r_*
#   L4a 入力確定   v_*（L4b を除く）
#   L3  ユニオン   u_type_tree / u_input
#   L4b 軸の適用   v_axis_* / v_z_element / u_axis_input / v_axis_input / v_axis_list
#       判定の確定 v_case_judgment / v_oracle_effective / v_oracle_text（u_input を参照するため L4b）
#   L6  エクスポート ex_*
#   L5  検証       ng_* / u_ng

L4B_FILES=(
    "v_axis_x"
    "v_axis_y"
    "v_axis_z"
    "v_z_element"
    "u_axis_input"
    "v_axis_input"
    "v_axis_list"
    "v_case_judgment"
    "v_oracle_effective"
    "v_oracle_text"
    "v_data_instruction"
)

L3_FILES=(
    "u_type_tree"
    "u_input"
)

is_in_list() {
    target="$1"
    shift
    for item in "$@"
    do
        if [ "${item}" = "${target}" ]; then
            return 0
        fi
    done
    return 1
}

run_sql() {
    sql_file="$1"

    echo "実行SQLファイル: ${sql_file}"

    sqlite3 "${DB_FILE}" < "${sql_file}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        echo "完了: ${sql_file}"
    else
        echo "ERROR: ${sql_file}"
    fi

    echo "---------------------------------"
}

shopt -s nullglob

# L1: 接頭辞のないもの
for sql_file in "${VIEW_DIR}"/*.sql
do
    name="$(basename "${sql_file}" .sql)"
    case "${name}" in
        r_*|v_*|u_*|ex_*|ng_*) continue ;;
    esac
    run_sql "${sql_file}"
done

# L2
for sql_file in "${VIEW_DIR}"/r_*.sql
do
    run_sql "${sql_file}"
done

# L4a（L4b を除く v_*）
for sql_file in "${VIEW_DIR}"/v_*.sql
do
    name="$(basename "${sql_file}" .sql)"
    if is_in_list "${name}" "${L4B_FILES[@]}"; then
        continue
    fi
    run_sql "${sql_file}"
done

# L3
for name in "${L3_FILES[@]}"
do
    run_sql "${VIEW_DIR}/${name}.sql"
done

# L4b
for name in "${L4B_FILES[@]}"
do
    run_sql "${VIEW_DIR}/${name}.sql"
done

# L6
for sql_file in "${VIEW_DIR}"/ex_*.sql
do
    run_sql "${sql_file}"
done

# L5（u_ng は ng_* を束ねるため最後）
for sql_file in "${VIEW_DIR}"/ng_*.sql
do
    run_sql "${sql_file}"
done

run_sql "${VIEW_DIR}/u_ng.sql"

echo "================================="
echo "Create Views 完了"
echo "================================="
