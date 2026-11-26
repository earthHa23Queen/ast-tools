#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
VIEW_DIR="${SQLITE_DIR}/view"

echo "================================="
echo "Drop Views 開始"
echo "================================="

# view ディレクトリの SQL ファイル名 = ビュー名。
# 依存の向きと逆（上から下）に削除する。
#   L5 → L6 → L4b・L3・L4a（v_*・u_*）→ L2（r_*）→ L1（接頭辞なし）
drop_view() {
    view_name="$1"
    sql="DROP VIEW IF EXISTS \"${view_name}\";"

    echo "実行SQL: ${sql}"

    sqlite3 "${DB_FILE}" "${sql}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        echo "完了: ${view_name}"
    else
        echo "ERROR: ${view_name}"
    fi

    echo "---------------------------------"
}

drop_group() {
    pattern="$1"

    for sql_file in "${VIEW_DIR}"/${pattern}
    do
        drop_view "$(basename "${sql_file}" .sql)"
    done
}

shopt -s nullglob

# L5
drop_view "u_ng"
drop_group "ng_*.sql"

# L6
drop_group "ex_*.sql"

# L4b・L3・L4a
for sql_file in "${VIEW_DIR}"/v_*.sql "${VIEW_DIR}"/u_*.sql
do
    name="$(basename "${sql_file}" .sql)"
    if [ "${name}" = "u_ng" ]; then
        continue
    fi
    drop_view "${name}"
done

# L2
drop_group "r_*.sql"

# L1
for sql_file in "${VIEW_DIR}"/*.sql
do
    name="$(basename "${sql_file}" .sql)"
    case "${name}" in
        r_*|v_*|u_*|ex_*|ng_*) continue ;;
    esac
    drop_view "${name}"
done

echo "================================="
echo "Drop Views 完了"
echo "================================="
