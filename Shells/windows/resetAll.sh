#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

START_EPOCH="$(date +%s)"

echo "================================="
echo "Reset All 開始"
echo "================================="

# 依存の向きと逆に消し、下から順に作り直す。
#   ビュー → インデックス → テーブル（廃止テーブルを含む）
#   → テーブル → インデックス → ビュー
#
# 廃止テーブル（旧Cleaner7CSV由来など）の削除は、
# SQLite/drop/ の SQL に書かれたものを dropTables.sh がすべて実行する。
#
# データはすべて消える。実行後は、次の順で入れ直すこと。
#   importMaster.sh → importCleaner.sh → setConfig.sh

bash "${SCRIPT_DIR}/dropViews.sh"
bash "${SCRIPT_DIR}/dropIndexes.sh"
bash "${SCRIPT_DIR}/dropTables.sh"

bash "${SCRIPT_DIR}/createTables.sh"
bash "${SCRIPT_DIR}/createIndexes.sh"
bash "${SCRIPT_DIR}/createViews.sh"

bash "${SCRIPT_DIR}/importMaster.sh"
bash "${SCRIPT_DIR}/importCleaner.sh"
bash "${SCRIPT_DIR}/setConfig.sh"

echo "================================="
echo "Reset All 完了"
ELAPSED=$(($(date +%s) - START_EPOCH))
echo "$((ELAPSED / 60))min $((ELAPSED % 60))secで完了しました"
echo "================================="
# echo "データは空です。次の順で入れ直してください。"
# echo "  1. importMaster.sh"
# echo "  2. importCleaner.sh"
# echo "  3. setConfig.sh"
