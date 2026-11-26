#!/usr/bin/env bash
# ============================================================
# packageTestSpecInput.sh
#
# テスト仕様書生成 AI へ渡す入力アーカイブを作成する。
# （旧 generateTestSpecPrompt.sh の置き換え。プロンプトへの埋め込みは行わない）
#
# 出力
#   SQLite/results/test_spec_generation_input/         … 作業ディレクトリ
#   SQLite/results/test_spec_generation_input.tar.gz   … AI に添付するアーカイブ
#
# アーカイブ内のパスは、プロンプト（prompt_test_spec_generation.md）の
# 第1.1節と一致させている。変更するときは両方を同時に直すこと。
#
# プロジェクト情報
#   config.json の projectInfoFiles（setConfig.sh が v_config の project_info_files に投入）の
#   各ファイルを、project/ に「一覧の順番_ファイル名」（例: 01_README.md）でコピーする。
#   一覧が空のとき、ファイルが見つからないときは、警告を表示して続行する（エラーにはしない）。
#
# ソースの構造（Cleaner の5表）
#   exportAiInput.sh が SQLite から書き出した5つの CSV（SQLite/results/ai_ast/）を、ast/ にコピーする。
#
# テスト仕様書フォーマット（test-spec-format.md）は渡さない。
#   AI への列の説明は、プロンプトの第8章に書いてある。
#
# 注意
#   exportAiInput.sh を内部で実行し、候補・対象のスナップショットを固定する。
#   AI に渡す内容と、取り込み後の検証に使う内容を一致させるため、
#   アーカイブの作成とスナップショットの固定は必ず同時に行う。
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

SQLITE_DIR="${REPOSITORY_ROOT}/SQLite"
DB_FILE="${SQLITE_DIR}/ast_tools.db"
RESULT_DIR="${SQLITE_DIR}/results"

DATA_MASTER_DIR="${REPOSITORY_ROOT}/Docs/10_DataMaster"
PROMPT_DIR="${REPOSITORY_ROOT}/Docs/20_Prompt"

PACKAGE_NAME="test_spec_generation_input"
PACKAGE_DIR="${RESULT_DIR}/${PACKAGE_NAME}"
PACKAGE_FILE="${RESULT_DIR}/${PACKAGE_NAME}.tar.gz"

# コピー元
PROMPT_FILE="${PROMPT_DIR}/prompt_test_spec_generation.md"

MIRROR_SPEC="${DATA_MASTER_DIR}/mirror_principle_spec.md"
MIRROR_X="${DATA_MASTER_DIR}/mirror_x_axis.csv"
MIRROR_Y="${DATA_MASTER_DIR}/mirror_y_axis.csv"
MIRROR_Z="${DATA_MASTER_DIR}/mirror_z_axis.csv"
QUALITY_PRIORITY_TABLE="${DATA_MASTER_DIR}/quality_priority_table.md"
PROJECT_QUALITY_LEVEL_TEMPLATE="${DATA_MASTER_DIR}/project_quality_level.md"

CASE_NO_RULE="${DATA_MASTER_DIR}/case_no_rule.md"

ORACLE_VOCABULARY="${DATA_MASTER_DIR}/oracle_vocabulary.csv"
ORACLE_OBSERVATION_RELATION="${DATA_MASTER_DIR}/oracle_observation_relation.csv"

AI_TARGET_CSV="${RESULT_DIR}/ai_target.csv"
AI_INPUT_CSV="${RESULT_DIR}/ai_input.csv"
AI_COLLABORATOR_CSV="${RESULT_DIR}/ai_collaborator.csv"
AI_INPUT_EXCLUDED_CSV="${RESULT_DIR}/ai_input_excluded.csv"
AI_ORACLE_CANDIDATE_CSV="${RESULT_DIR}/ai_oracle_candidate.csv"

AST_RESULT_DIR="${RESULT_DIR}/ai_ast"
AST_CSV_NAMES=(
    "source_file_level_cleaner.csv"
    "method_level_cleaner.csv"
    "field_level_cleaner.csv"
    "type_level_cleaner.csv"
    "object_level_cleaner.csv"
)

# ------------------------------------------------------------
# 共通処理
# ------------------------------------------------------------

# 必須ファイルの確認（無い、または空なら失敗）
require_file() {
    label="$1"
    file="$2"

    if [ ! -s "${file}" ]; then
        echo "ERROR: ${label} がありません（または空です）: ${file}"
        return 1
    fi

    echo "確認: ${label}"
    return 0
}

# そのままコピーする（CR のみ除去）
copy_text() {
    source_file="$1"
    destination_file="$2"

    sed -e 's/\r$//' "${source_file}" > "${destination_file}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        echo "コピー完了: ${destination_file#${PACKAGE_DIR}/}"
    else
        echo "ERROR: コピー失敗: ${source_file}"
        return 1
    fi

    return 0
}

# 先頭の BOM と CR を除去してコピーする（CSV 用）
copy_csv() {
    source_file="$1"
    destination_file="$2"

    sed -e '1s/^\xEF\xBB\xBF//' -e 's/\r$//' "${source_file}" > "${destination_file}"
    result=$?

    if [ "${result}" -eq 0 ]; then
        echo "コピー完了: ${destination_file#${PACKAGE_DIR}/}"
    else
        echo "ERROR: コピー失敗: ${source_file}"
        return 1
    fi

    return 0
}

# ファイル内の差し込み口を値へ置き換える（値に & や \ が含まれても崩れないよう awk で行う）
replace_value() {
    target_file="$1"
    placeholder="$2"
    value="$3"

    awk \
        -v placeholder="${placeholder}" \
        -v value="${value}" \
        '
        {
            line = $0

            while (index(line, placeholder) > 0) {
                position = index(line, placeholder)
                before = substr(line, 1, position - 1)
                after = substr(line, position + length(placeholder))
                line = before value after
            }

            print line
        }
        ' \
        "${target_file}" \
        > "${target_file}.tmp" &&
    mv "${target_file}.tmp" "${target_file}"

    echo "差し込み: ${placeholder} = ${value}"
}

get_config() {
    key="$1"
    sqlite3 -noheader "${DB_FILE}" \
        "SELECT config_value FROM v_config WHERE config_key = '${key}';" |
        sed 's/\r$//'
}

echo "================================="
echo "Package Test Specification Input 開始"
echo "================================="

# ------------------------------------------------------------
# 1. AI 入力の出力とスナップショットの固定
# ------------------------------------------------------------
echo "テスト仕様生成用CSVを出力します。"
echo "（候補・対象のスナップショットも、ここで固定されます）"
echo "---------------------------------"

bash "${SCRIPT_DIR}/exportAiInput.sh" || exit 1

echo "---------------------------------"

# ------------------------------------------------------------
# 2. 必須ファイルの確認
# ------------------------------------------------------------
echo "================================="
echo "必要ファイルを確認します"
echo "================================="

require_file "テスト仕様書生成プロンプト" "${PROMPT_FILE}" || exit 2
require_file "鏡の原理 基本仕様" "${MIRROR_SPEC}" || exit 2
require_file "X軸カタログ" "${MIRROR_X}" || exit 2
require_file "Y軸カタログ" "${MIRROR_Y}" || exit 2
require_file "Z軸カタログ" "${MIRROR_Z}" || exit 2
require_file "品質観点優先順位表" "${QUALITY_PRIORITY_TABLE}" || exit 2
require_file "プロジェクト品質要求水準（テンプレート）" "${PROJECT_QUALITY_LEVEL_TEMPLATE}" || exit 2
require_file "CaseNo採番ルール" "${CASE_NO_RULE}" || exit 2
require_file "ai_target.csv" "${AI_TARGET_CSV}" || exit 2
require_file "ai_input.csv" "${AI_INPUT_CSV}" || exit 2
require_file "ai_collaborator.csv" "${AI_COLLABORATOR_CSV}" || exit 2
require_file "ai_input_excluded.csv" "${AI_INPUT_EXCLUDED_CSV}" || exit 2
require_file "ai_oracle_candidate.csv" "${AI_ORACLE_CANDIDATE_CSV}" || exit 2
require_file "オラクルの語彙" "${ORACLE_VOCABULARY}" || exit 2
require_file "オラクルの観測対象×関係の組み合わせ" "${ORACLE_OBSERVATION_RELATION}" || exit 2

for ast_csv_name in "${AST_CSV_NAMES[@]}"
do
    require_file "ソースの構造 ${ast_csv_name}" "${AST_RESULT_DIR}/${ast_csv_name}" || exit 2
done

# ------------------------------------------------------------
# 3. 設定値の取得
#    候補の絞り込みに使った値と、AI に渡す値を同じにするため、
#    config.json から setConfig.sh が投入した v_config を読む。
# ------------------------------------------------------------
echo "================================="
echo "設定値を取得します"
echo "================================="

PROJECT_QUALITY_LEVEL="$(sqlite3 -noheader "${DB_FILE}" "SELECT quality_level FROM ex_prompt_header;" | sed 's/\r$//')"

if [ -z "${PROJECT_QUALITY_LEVEL}" ]; then
    echo "ERROR: 品質レベルが設定されていません。setConfig.sh を先に実行してください。"
    exit 1
fi

# CaseNo のシステムID。形式は固定（case_no_rule.md）で、
# テスト仕様書の取込時に SQL が採番する。差し込むのはシステムID だけ。
# 未設定のときの既定値は、set_ast_db_config.sql と同じ TEMP。
CASE_NO_PREFIX="$(get_config case_no_prefix)"
CASE_NO_PREFIX="${CASE_NO_PREFIX:-TEMP}"

echo "品質レベル        : ${PROJECT_QUALITY_LEVEL}"
echo "CaseNo システムID : ${CASE_NO_PREFIX}"

# ------------------------------------------------------------
# 4. 作業ディレクトリの作成とコピー
#    削除するのは、この処理の作業ディレクトリとアーカイブだけ。
# ------------------------------------------------------------
echo "================================="
echo "入力ファイルをコピーします"
echo "================================="

rm -rf "${PACKAGE_DIR}"
rm -f "${PACKAGE_FILE}"

mkdir -p "${PACKAGE_DIR}/prompt"
mkdir -p "${PACKAGE_DIR}/mirror"
mkdir -p "${PACKAGE_DIR}/spec_format"
mkdir -p "${PACKAGE_DIR}/input"
mkdir -p "${PACKAGE_DIR}/oracle"
mkdir -p "${PACKAGE_DIR}/project"
mkdir -p "${PACKAGE_DIR}/ast"

copy_text "${PROMPT_FILE}" "${PACKAGE_DIR}/prompt/prompt_test_spec_generation.md" || exit 2

copy_text "${MIRROR_SPEC}" "${PACKAGE_DIR}/mirror/mirror_principle_spec.md" || exit 2
copy_csv  "${MIRROR_X}" "${PACKAGE_DIR}/mirror/mirror_x_axis.csv" || exit 2
copy_csv  "${MIRROR_Y}" "${PACKAGE_DIR}/mirror/mirror_y_axis.csv" || exit 2
copy_csv  "${MIRROR_Z}" "${PACKAGE_DIR}/mirror/mirror_z_axis.csv" || exit 2
copy_text "${QUALITY_PRIORITY_TABLE}" "${PACKAGE_DIR}/mirror/quality_priority_table.md" || exit 2
copy_text "${PROJECT_QUALITY_LEVEL_TEMPLATE}" "${PACKAGE_DIR}/mirror/project_quality_level.md" || exit 2

copy_text "${CASE_NO_RULE}" "${PACKAGE_DIR}/spec_format/case_no_rule.md" || exit 2

copy_csv "${AI_TARGET_CSV}" "${PACKAGE_DIR}/input/ai_target.csv" || exit 2
copy_csv "${AI_INPUT_CSV}" "${PACKAGE_DIR}/input/ai_input.csv" || exit 2
copy_csv "${AI_COLLABORATOR_CSV}" "${PACKAGE_DIR}/input/ai_collaborator.csv" || exit 2
copy_csv "${AI_INPUT_EXCLUDED_CSV}" "${PACKAGE_DIR}/input/ai_input_excluded.csv" || exit 2
copy_csv "${AI_ORACLE_CANDIDATE_CSV}" "${PACKAGE_DIR}/input/ai_oracle_candidate.csv" || exit 2

copy_csv "${ORACLE_VOCABULARY}" "${PACKAGE_DIR}/oracle/oracle_vocabulary.csv" || exit 2
copy_csv "${ORACLE_OBSERVATION_RELATION}" "${PACKAGE_DIR}/oracle/oracle_observation_relation.csv" || exit 2

for ast_csv_name in "${AST_CSV_NAMES[@]}"
do
    copy_csv "${AST_RESULT_DIR}/${ast_csv_name}" "${PACKAGE_DIR}/ast/${ast_csv_name}" || exit 2
done

# ------------------------------------------------------------
# プロジェクト情報（README など、ユーザーが config.json の projectInfoFiles に書いたファイル）
#   ファイルの種類を問わないため、内容は変えずにそのままコピーする。
#   名前は「一覧の順番（2桁）_ファイル名」。同じ名前のファイルがぶつからないようにする。
#   一覧が空のとき、ファイルが見つからないときは、警告を表示して続行する。
# ------------------------------------------------------------
echo "---------------------------------"
echo "プロジェクト情報をコピーします"
echo "---------------------------------"

project_info_list="$(sqlite3 -noheader -separator "$(printf '\t')" "${DB_FILE}" \
    "SELECT CAST(j.key AS integer) + 1, j.value
       FROM v_config c, json_each(c.config_value) j
      WHERE c.config_key = 'project_info_files'
        AND json_valid(c.config_value)
      ORDER BY CAST(j.key AS integer);" | sed 's/\r$//')"

project_info_count=0
project_info_missing=0

if [ -z "${project_info_list}" ]; then
    echo "WARNING: プロジェクト情報のファイル一覧が空です（config.json の projectInfoFiles）。"
    echo "         プロジェクト情報を含めずに続行します。"
else
    while IFS="$(printf '\t')" read -r project_info_no project_info_path
    do
        if [ -z "${project_info_path}" ]; then
            continue
        fi

        if [ ! -f "${project_info_path}" ]; then
            echo "WARNING: プロジェクト情報のファイルが見つかりません: ${project_info_path}"
            project_info_missing=$((project_info_missing + 1))
            continue
        fi

        project_info_name="$(printf '%02d' "${project_info_no}")_$(basename "${project_info_path}")"

        cp "${project_info_path}" "${PACKAGE_DIR}/project/${project_info_name}"
        copy_result=$?

        if [ "${copy_result}" -eq 0 ]; then
            echo "コピー完了: project/${project_info_name}"
            project_info_count=$((project_info_count + 1))
        else
            echo "WARNING: コピー失敗: ${project_info_path}"
            project_info_missing=$((project_info_missing + 1))
        fi
    done <<EOF_PROJECT_INFO
${project_info_list}
EOF_PROJECT_INFO
fi

echo "プロジェクト情報: ${project_info_count}件（見つからない・コピー失敗 ${project_info_missing}件）"

# ------------------------------------------------------------
# 5. 設定値の差し込み
# ------------------------------------------------------------
echo "================================="
echo "設定値を差し込みます"
echo "================================="

QUALITY_FILE="${PACKAGE_DIR}/mirror/project_quality_level.md"
CASE_NO_FILE="${PACKAGE_DIR}/spec_format/case_no_rule.md"

replace_value "${QUALITY_FILE}" '{{PROJECT_QUALITY_LEVEL}}' "${PROJECT_QUALITY_LEVEL}"

replace_value "${CASE_NO_FILE}" '{{CASE_NO_PREFIX}}' "${CASE_NO_PREFIX}"

# 差し込み漏れがあれば中止する（AI が未設定の差し込み口を読むと、採番が揺れるため）
remaining="$(grep -n '{{' "${QUALITY_FILE}" "${CASE_NO_FILE}")"

if [ -n "${remaining}" ]; then
    echo "ERROR: 差し込み漏れがあります。"
    echo "${remaining}"
    exit 2
fi

echo "差し込み漏れなし"

# ------------------------------------------------------------
# 6. 圧縮
# ------------------------------------------------------------
echo "================================="
echo "入力アーカイブを圧縮します"
echo "================================="

cd "${RESULT_DIR}" || exit 2

tar \
    -czf \
    "$(basename "${PACKAGE_FILE}")" \
    "$(basename "${PACKAGE_DIR}")"

tar_result=$?

cd "${REPOSITORY_ROOT}" || exit 2

if [ "${tar_result}" -ne 0 ]; then
    echo "ERROR: 圧縮に失敗しました: ${PACKAGE_FILE}"
    exit 2
fi

# ------------------------------------------------------------
# 7. 件数の表示（スナップショットの件数）
# ------------------------------------------------------------
target_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM test_spec_validation_targets;" | sed 's/\r$//')"
input_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(DISTINCT inputKey) FROM test_spec_validation_inputs;" | sed 's/\r$//')"
oracle_candidate_count="$(sqlite3 -noheader "${DB_FILE}" "SELECT COUNT(*) FROM test_spec_validation_oracle_candidates;" | sed 's/\r$//')"

echo "================================="
echo "Package Test Specification Input 完了"
echo "================================="
echo "対象数（スナップショット）: ${target_count}"
echo "入力数（スナップショット）: ${input_count}"
echo "観測対象の候補数（スナップショット）: ${oracle_candidate_count}"
echo "プロジェクト情報: ${project_info_count}件"
echo "アーカイブ: ${PACKAGE_FILE}"
echo "---------------------------------"
echo "次の作業"
echo "  1. アーカイブを AI に添付し、Docs/20_Prompt/SQLiteTestSpecChat.txt の起動文を貼る"
echo "  2. AI が出力した test_spec.csv を ${RESULT_DIR} に置く"
echo "  3. importTestSpec.sh を実行する"
