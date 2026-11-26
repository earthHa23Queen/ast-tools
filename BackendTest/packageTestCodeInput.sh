#!/usr/bin/env bash
# ============================================================
# packageTestCodeInput.sh
#
# テストコード生成 AI へ渡す入力アーカイブを作成する。
# （旧 generater_testcode_prompt.sh の置き換え）
#
# 出力
#   BackendTest/results/testcode_generation_input/         … 作業ディレクトリ
#   BackendTest/results/testcode_generation_input.tar.gz   … AI に添付するアーカイブ
#
# アーカイブ内のパスは、プロンプト（BackendTest_<フレームワーク>_Generation.md）の
# 第1.1節と一致させている。変更するときは両方を同時に直すこと。
#
# 仕様書生成の AI が見たものと同じものを渡すため、次は仕様書生成のアーカイブの
# 作業ディレクトリ（SQLite/results/test_spec_generation_input/）からコピーする。
#   input/ai_target.csv・ai_collaborator.csv、ast/ の5表、
#   oracle/ の語彙・組み合わせ、project/、mirror/project_quality_level.md
#
# 既知の落とし穴（TestGen_KnownPitfalls.md）は、「共通」と対象のフレームワークの
# 項目だけを取り出して渡す。
#
# 対象のビルドのファイル（environment/）は、対象アプリのディレクトリから親へ
# さかのぼって探す。project/ に同じ名前のファイルがあれば、そちらで上書きする。
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

BACKEND_TEST_DIR="${REPOSITORY_ROOT}/BackendTest"
LANGUAGE_ENV_DIR="${BACKEND_TEST_DIR}/languages"
OUTPUT_DIR="${BACKEND_TEST_DIR}/results"

SQLITE_RESULT_DIR="${REPOSITORY_ROOT}/SQLite/results"
SPEC_PACKAGE_DIR="${SQLITE_RESULT_DIR}/test_spec_generation_input"

DATA_MASTER_DIR="${REPOSITORY_ROOT}/Docs/10_DataMaster"
LANGUAGE_DESIGN_DIR="${DATA_MASTER_DIR}/languages"
PROMPT_DIR="${REPOSITORY_ROOT}/Docs/20_Prompt"
TOOL_DESIGN_DIR="${REPOSITORY_ROOT}/Docs/04_ToolDesign"

PACKAGE_NAME="testcode_generation_input"
PACKAGE_DIR="${OUTPUT_DIR}/${PACKAGE_NAME}"
PACKAGE_FILE="${OUTPUT_DIR}/${PACKAGE_NAME}.tar.gz"

# 言語によらないもの
MIRROR_PRINCIPLE_SPEC="${DATA_MASTER_DIR}/mirror_principle_spec.md"
ORACLE_STUB_PATTERN="${DATA_MASTER_DIR}/oracle_stub_pattern.csv"
ORACLE_INSPECTION_PROMPT="${PROMPT_DIR}/Oracle_Inspection.md"
PITFALLS_FILE="${PROMPT_DIR}/TestGen_KnownPitfalls.md"

TEST_SPEC_VALIDATION="${SQLITE_RESULT_DIR}/test_spec_validation.csv"
TEST_SPEC_VALIDATION_NG="${SQLITE_RESULT_DIR}/test_spec_validation_ng.csv"
TEST_SPEC_ORACLE_OVERRIDE="${SQLITE_RESULT_DIR}/test_spec_oracle_override.csv"
TEST_DATA_INSTRUCTION="${SQLITE_RESULT_DIR}/test_data_instruction.csv"
TEST_DATA_CONTAINER_NO_CHILD="${SQLITE_RESULT_DIR}/test_data_container_no_child.csv"

AST_CSV_NAMES=(
    "source_file_level_cleaner.csv"
    "method_level_cleaner.csv"
    "field_level_cleaner.csv"
    "type_level_cleaner.csv"
    "object_level_cleaner.csv"
)

# 言語の選択で決まるもの
SELECTED_TARGET_NAME=""
SELECTED_LANGUAGE=""
TEST_FRAMEWORK=""
AST_CONFIG_FILE=""
AST_CONFIG_TYPE=""
TARGET_APP_DIR_KEY=""
RUNTIME_DESIGN_FILE=""

selectLanguage() {
    while true
    do
        echo "================================="
        echo "Backend Test対象言語を選択してください"
        echo "================================="
        echo "Java       [1]"
        echo "TypeScript [2]"
        echo "C#         [3]"
        echo "Go         [4]"
        echo "PHP        [5]"
        echo "Python     [6]"
        echo "Ruby       [7]"
        echo "================================="

        read -r -p "選択値を入力してください: " selected_value

        RUNTIME_DESIGN_FILE=""

        case "${selected_value}" in
            1)
                SELECTED_TARGET_NAME="Java"
                SELECTED_LANGUAGE="java"
                TEST_FRAMEWORK="JUnit"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/Java/config.json"
                AST_CONFIG_TYPE="json"
                TARGET_APP_DIR_KEY="targetAppDir"
                RUNTIME_DESIGN_FILE="${TOOL_DESIGN_DIR}/Java/ツール詳細設計書_java_test_library.md"
                ;;
            2)
                SELECTED_TARGET_NAME="TypeScript"
                SELECTED_LANGUAGE="typescript"
                TEST_FRAMEWORK="Jest"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/Typescript/config.ts"
                AST_CONFIG_TYPE="typescript"
                TARGET_APP_DIR_KEY="TARGET_APP_DIR"
                ;;
            3)
                SELECTED_TARGET_NAME="C#"
                SELECTED_LANGUAGE="csharp"
                TEST_FRAMEWORK="XUnit"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/Csharp/config.json"
                AST_CONFIG_TYPE="json"
                TARGET_APP_DIR_KEY="targetAppDir"
                ;;
            4)
                SELECTED_TARGET_NAME="Go"
                SELECTED_LANGUAGE="go"
                TEST_FRAMEWORK="Gotest"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/Go/config.json"
                AST_CONFIG_TYPE="json"
                TARGET_APP_DIR_KEY="targetAppDir"
                ;;
            5)
                SELECTED_TARGET_NAME="PHP"
                SELECTED_LANGUAGE="php"
                TEST_FRAMEWORK="PHPUnit"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/PHP/config.json"
                AST_CONFIG_TYPE="json"
                TARGET_APP_DIR_KEY="targetAppDir"
                ;;
            6)
                SELECTED_TARGET_NAME="Python"
                SELECTED_LANGUAGE="python"
                TEST_FRAMEWORK="Pytest"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/Python/config.json"
                AST_CONFIG_TYPE="json"
                TARGET_APP_DIR_KEY="targetAppDir"
                ;;
            7)
                SELECTED_TARGET_NAME="Ruby"
                SELECTED_LANGUAGE="ruby"
                TEST_FRAMEWORK="RSpec"
                AST_CONFIG_FILE="${REPOSITORY_ROOT}/Ruby/config.json"
                AST_CONFIG_TYPE="json"
                TARGET_APP_DIR_KEY="targetAppDir"
                ;;
            *)
                echo "入力された値に対応する対象はありません。"
                echo "もう一度選択してください。"
                echo "---------------------------------"
                continue
                ;;
        esac

        GENERATION_PROMPT_FILE="${PROMPT_DIR}/BackendTest_${TEST_FRAMEWORK}_Generation.md"
        ORACLE_MAPPING_FILE="${PROMPT_DIR}/${TEST_FRAMEWORK}_OracleMapping.md"
        DESIGN_YAML_FILE="${LANGUAGE_DESIGN_DIR}/${TEST_FRAMEWORK}DesignYAML.md"
        LANGUAGE_ENV_CSV="${LANGUAGE_ENV_DIR}/${SELECTED_LANGUAGE}.csv"

        while true
        do
            echo "---------------------------------"
            echo "選択言語              : ${SELECTED_TARGET_NAME}"
            echo "テストフレームワーク  : ${TEST_FRAMEWORK}"
            echo "生成プロンプト        : ${GENERATION_PROMPT_FILE}"
            echo "判定の書き方          : ${ORACLE_MAPPING_FILE}"
            echo "設計YAML              : ${DESIGN_YAML_FILE}"
            echo "ランタイムの設計書    : ${RUNTIME_DESIGN_FILE:-（未設定）}"
            echo "---------------------------------"

            read -r -p "この内容で実行しますか？ [y/n]: " confirm_value

            case "${confirm_value}" in
                y|Y)
                    echo "選択を確定しました: ${SELECTED_TARGET_NAME}"
                    return 0
                    ;;
                n|N)
                    echo "対象選択へ戻ります。"
                    echo "---------------------------------"
                    break
                    ;;
                *)
                    echo "yまたはnを入力してください。"
                    ;;
            esac
        done
    done
}

# 必須ファイルの確認（無い、または空なら失敗）
require_file() {
    label="$1"
    file="$2"

    if [ -z "${file}" ]; then
        echo "ERROR: ${label} が設定されていません（この言語では未対応）。"
        return 1
    fi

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

    if [ $? -eq 0 ]; then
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

    if [ $? -eq 0 ]; then
        echo "コピー完了: ${destination_file#${PACKAGE_DIR}/}"
    else
        echo "ERROR: コピー失敗: ${source_file}"
        return 1
    fi

    return 0
}

# 内容を変えずにコピーする（プロジェクト情報・ビルドのファイル用）
copy_raw() {
    source_file="$1"
    destination_file="$2"

    cp "${source_file}" "${destination_file}"

    if [ $? -eq 0 ]; then
        echo "コピー完了: ${destination_file#${PACKAGE_DIR}/}"
    else
        echo "ERROR: コピー失敗: ${source_file}"
        return 1
    fi

    return 0
}

readJsonValue() {
    grep -m 1 "\"$2\"" "$1" |
        sed -E 's/^[^:]*:[[:space:]]*"([^"]*)".*/\1/'
}

readTypeScriptValue() {
    grep -m 1 -E "export const $2[[:space:]]*=" "$1" |
        sed -E "s/^[^=]*=[[:space:]]*[\"']([^\"']*)[\"'].*/\1/"
}

readTargetAppDirectory() {
    if [ "${AST_CONFIG_TYPE}" = "json" ]; then
        readJsonValue "${AST_CONFIG_FILE}" "${TARGET_APP_DIR_KEY}"
    else
        readTypeScriptValue "${AST_CONFIG_FILE}" "${TARGET_APP_DIR_KEY}"
    fi
}

echo "================================="
echo "Package Test Code Input 開始"
echo "================================="

selectLanguage

# ------------------------------------------------------------
# 1. 必須ファイルの確認
# ------------------------------------------------------------
echo "================================="
echo "必要ファイルを確認します"
echo "================================="

require_file "生成プロンプト（本体）" "${GENERATION_PROMPT_FILE}" || exit 2
require_file "オラクルの点検" "${ORACLE_INSPECTION_PROMPT}" || exit 2
require_file "判定の書き方" "${ORACLE_MAPPING_FILE}" || exit 2
require_file "既知の落とし穴" "${PITFALLS_FILE}" || exit 2
require_file "設計YAML" "${DESIGN_YAML_FILE}" || exit 2
require_file "ランタイムの詳細設計書" "${RUNTIME_DESIGN_FILE}" || exit 2
require_file "鏡の原理 基本仕様" "${MIRROR_PRINCIPLE_SPEC}" || exit 2
require_file "スタブの生成パターン" "${ORACLE_STUB_PATTERN}" || exit 2
require_file "言語環境定義CSV" "${LANGUAGE_ENV_CSV}" || exit 2
require_file "AST config" "${AST_CONFIG_FILE}" || exit 2

require_file "テスト仕様書" "${TEST_SPEC_VALIDATION}" || exit 2
require_file "テストデータ指示" "${TEST_DATA_INSTRUCTION}" || exit 2

# ng と書き換えの記録は、0件のとき見出しだけになる。見出しがあれば足りる。
for optional_csv in "${TEST_SPEC_VALIDATION_NG}" "${TEST_SPEC_ORACLE_OVERRIDE}"
do
    if [ ! -f "${optional_csv}" ]; then
        echo "ERROR: ありません: ${optional_csv}（refreshValidation.sh を実行してください）"
        exit 2
    fi
done

# 要素の子行が無いコンテナの一覧も、0件のとき見出しだけになる。
if [ ! -f "${TEST_DATA_CONTAINER_NO_CHILD}" ]; then
    echo "ERROR: ありません: ${TEST_DATA_CONTAINER_NO_CHILD}（exportDataInstruction.sh を実行してください）"
    exit 2
fi

if [ ! -d "${SPEC_PACKAGE_DIR}" ]; then
    echo "ERROR: 仕様書生成のアーカイブの作業ディレクトリがありません: ${SPEC_PACKAGE_DIR}"
    echo "packageTestSpecInput.sh で作成したものを使います。"
    exit 2
fi

require_file "品質要求水準（差し込み済み）" "${SPEC_PACKAGE_DIR}/mirror/project_quality_level.md" || exit 2
require_file "ai_target.csv" "${SPEC_PACKAGE_DIR}/input/ai_target.csv" || exit 2
require_file "ai_collaborator.csv" "${SPEC_PACKAGE_DIR}/input/ai_collaborator.csv" || exit 2
require_file "オラクルの語彙" "${SPEC_PACKAGE_DIR}/oracle/oracle_vocabulary.csv" || exit 2
require_file "オラクルの組み合わせ" "${SPEC_PACKAGE_DIR}/oracle/oracle_observation_relation.csv" || exit 2

for ast_csv_name in "${AST_CSV_NAMES[@]}"
do
    require_file "ソースの構造 ${ast_csv_name}" "${SPEC_PACKAGE_DIR}/ast/${ast_csv_name}" || exit 2
done

APP_DIR="$(readTargetAppDirectory)"

if [ -z "${APP_DIR}" ]; then
    echo "ERROR: AST config から対象アプリのディレクトリを取得できません。"
    echo "Config: ${AST_CONFIG_FILE}"
    echo "Key   : ${TARGET_APP_DIR_KEY}"
    exit 2
fi

APP_DIR="$(echo "${APP_DIR}" | sed 's#\\#/#g')"

if echo "${APP_DIR}" | grep -Eq '^[A-Za-z]:/'; then
    APP_DIR="$(cygpath -u "${APP_DIR}")"
fi

# ------------------------------------------------------------
# 2. 作業ディレクトリの作成
#    削除するのは、この処理の作業ディレクトリとアーカイブだけ。
# ------------------------------------------------------------
rm -rf "${PACKAGE_DIR}"
rm -f "${PACKAGE_FILE}"

for sub_dir in prompt design mirror test_spec instruction input ast oracle project environment
do
    mkdir -p "${PACKAGE_DIR}/${sub_dir}"
done

echo "================================="
echo "入力ファイルをコピーします"
echo "================================="

# prompt/
copy_text "${GENERATION_PROMPT_FILE}" "${PACKAGE_DIR}/prompt/$(basename "${GENERATION_PROMPT_FILE}")" || exit 2
copy_text "${ORACLE_INSPECTION_PROMPT}" "${PACKAGE_DIR}/prompt/Oracle_Inspection.md" || exit 2
copy_text "${ORACLE_MAPPING_FILE}" "${PACKAGE_DIR}/prompt/$(basename "${ORACLE_MAPPING_FILE}")" || exit 2

# 既知の落とし穴：前書きと、「共通」・対象のフレームワークの項目だけを取り出す
sed -e 's/\r$//' "${PITFALLS_FILE}" |
    awk -v target="${TEST_FRAMEWORK}" '
        function flush() {
            if (section != "" && keep) {
                printf "%s", section
            }
            section = ""
            keep = 0
        }
        /^## / {
            flush()
            in_item = 1
        }
        in_item == 0 {
            print
            next
        }
        {
            section = section $0 "\n"
        }
        /^- 対象：/ {
            if ($0 ~ /共通/ || index($0, target) > 0) {
                keep = 1
            }
        }
        END {
            flush()
        }
    ' > "${PACKAGE_DIR}/prompt/TestGen_KnownPitfalls.md" || exit 2

pitfall_count="$(grep -c '^## ' "${PACKAGE_DIR}/prompt/TestGen_KnownPitfalls.md")"
echo "コピー完了: prompt/TestGen_KnownPitfalls.md（${pitfall_count}項目）"

# design/
copy_text "${DESIGN_YAML_FILE}" "${PACKAGE_DIR}/design/$(basename "${DESIGN_YAML_FILE}")" || exit 2
copy_text "${RUNTIME_DESIGN_FILE}" "${PACKAGE_DIR}/design/$(basename "${RUNTIME_DESIGN_FILE}")" || exit 2

# mirror/
copy_text "${MIRROR_PRINCIPLE_SPEC}" "${PACKAGE_DIR}/mirror/mirror_principle_spec.md" || exit 2
copy_text "${SPEC_PACKAGE_DIR}/mirror/project_quality_level.md" "${PACKAGE_DIR}/mirror/project_quality_level.md" || exit 2

# test_spec/
copy_csv "${TEST_SPEC_VALIDATION}" "${PACKAGE_DIR}/test_spec/test_spec_validation.csv" || exit 2
copy_csv "${TEST_SPEC_VALIDATION_NG}" "${PACKAGE_DIR}/test_spec/test_spec_validation_ng.csv" || exit 2
copy_csv "${TEST_SPEC_ORACLE_OVERRIDE}" "${PACKAGE_DIR}/test_spec/test_spec_oracle_override.csv" || exit 2

# instruction/
copy_csv "${TEST_DATA_INSTRUCTION}" "${PACKAGE_DIR}/instruction/test_data_instruction.csv" || exit 2
copy_csv "${TEST_DATA_CONTAINER_NO_CHILD}" "${PACKAGE_DIR}/instruction/test_data_container_no_child.csv" || exit 2

# input/
copy_csv "${SPEC_PACKAGE_DIR}/input/ai_target.csv" "${PACKAGE_DIR}/input/ai_target.csv" || exit 2
copy_csv "${SPEC_PACKAGE_DIR}/input/ai_collaborator.csv" "${PACKAGE_DIR}/input/ai_collaborator.csv" || exit 2

# ast/
for ast_csv_name in "${AST_CSV_NAMES[@]}"
do
    copy_csv "${SPEC_PACKAGE_DIR}/ast/${ast_csv_name}" "${PACKAGE_DIR}/ast/${ast_csv_name}" || exit 2
done

# oracle/
copy_csv "${SPEC_PACKAGE_DIR}/oracle/oracle_vocabulary.csv" "${PACKAGE_DIR}/oracle/oracle_vocabulary.csv" || exit 2
copy_csv "${SPEC_PACKAGE_DIR}/oracle/oracle_observation_relation.csv" "${PACKAGE_DIR}/oracle/oracle_observation_relation.csv" || exit 2
copy_csv "${ORACLE_STUB_PATTERN}" "${PACKAGE_DIR}/oracle/oracle_stub_pattern.csv" || exit 2

# project/：仕様書生成のアーカイブと同じもの（無ければ警告して続行）
project_info_count=0

for project_file in "${SPEC_PACKAGE_DIR}/project/"*
do
    if [ -f "${project_file}" ]; then
        copy_raw "${project_file}" "${PACKAGE_DIR}/project/$(basename "${project_file}")" || exit 2
        project_info_count=$((project_info_count + 1))
    fi
done

if [ "${project_info_count}" -eq 0 ]; then
    echo "WARNING: プロジェクト情報がありません。プロジェクト情報を含めずに続行します。"
fi

# ------------------------------------------------------------
# 3. 対象のビルドのファイル（environment/）
#    言語環境定義CSV の各ファイルを、対象アプリのディレクトリから親へさかのぼって探す。
# ------------------------------------------------------------
echo "================================="
echo "対象アプリの環境ファイルを取得します"
echo "================================="

environment_paths=()

while IFS=',' read -r environment_file_path code_fence
do
    environment_file_path="$(echo "${environment_file_path}" | sed 's/\r$//')"

    if [ "${environment_file_path}" = "filePath" ] || [ -z "${environment_file_path}" ]; then
        continue
    fi

    environment_paths+=("${environment_file_path}")

    search_directory="${APP_DIR}"
    found_environment_file=""

    while [ "${search_directory}" != "/" ]
    do
        if [ -f "${search_directory}/${environment_file_path}" ]; then
            found_environment_file="${search_directory}/${environment_file_path}"
            break
        fi

        parent_directory="$(dirname "${search_directory}")"

        if [ "${parent_directory}" = "${search_directory}" ]; then
            break
        fi

        search_directory="${parent_directory}"
    done

    if [ -n "${found_environment_file}" ]; then
        mkdir -p "$(dirname "${PACKAGE_DIR}/environment/${environment_file_path}")"
        copy_raw "${found_environment_file}" "${PACKAGE_DIR}/environment/${environment_file_path}" || exit 2
    else
        echo "未検出: ${environment_file_path}"
    fi
done < "${LANGUAGE_ENV_CSV}"

# project/ に同じ名前のビルドのファイルがあれば、そちらで上書きする
#   project/ のファイル名は「番号_元の名前」（例：03_pom.xml）。番号を外した名前で照らし合わせる。
#   言語環境定義CSV のパスは、ファイル名の部分（例：gradle/wrapper/gradle-wrapper.properties
#   なら gradle-wrapper.properties）で照らし合わせる。
for project_file in "${PACKAGE_DIR}/project/"*
do
    if [ ! -f "${project_file}" ]; then
        continue
    fi

    original_name="$(basename "${project_file}" | sed -E 's/^[0-9]+_//')"

    for environment_file_path in "${environment_paths[@]}"
    do
        if [ "$(basename "${environment_file_path}")" = "${original_name}" ]; then
            mkdir -p "$(dirname "${PACKAGE_DIR}/environment/${environment_file_path}")"
            copy_raw "${project_file}" "${PACKAGE_DIR}/environment/${environment_file_path}" || exit 2
            echo "上書き: environment/${environment_file_path}（project/ のもの）"
        fi
    done
done

# ------------------------------------------------------------
# 4. 圧縮
# ------------------------------------------------------------
echo "================================="
echo "入力アーカイブを圧縮します"
echo "================================="

cd "${OUTPUT_DIR}" || exit 2

tar -czf "$(basename "${PACKAGE_FILE}")" "$(basename "${PACKAGE_DIR}")"
tar_result=$?

cd "${REPOSITORY_ROOT}" || exit 2

if [ "${tar_result}" -ne 0 ]; then
    echo "ERROR: 圧縮に失敗しました: ${PACKAGE_FILE}"
    exit 2
fi

echo "================================="
echo "Package Test Code Input 完了"
echo "================================="
echo "言語                  : ${SELECTED_TARGET_NAME}"
echo "テストフレームワーク  : ${TEST_FRAMEWORK}"
echo "既知の落とし穴        : ${pitfall_count}項目"
echo "プロジェクト情報      : ${project_info_count}件"
echo "アーカイブ            : ${PACKAGE_FILE}"
