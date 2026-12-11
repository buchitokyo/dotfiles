#!/bin/bash
# 今のワークスペースに新しいタブを開発用の 4 分割で開く（prefix+c）
# 左上: nvim / 右上: claude / 左下: shell / 右下: shell
#
# 使い方:
#   tab-dev.sh [DIR]
# - ワークスペースとディレクトリは、いま選んでいるペインのものを使う
#   （キーから呼ぶと HERDR_ACTIVE_PANE_*、ペインの中から呼ぶと HERDR_PANE_ID が渡る）
# - DIR を渡すとそのディレクトリで開く
set -euo pipefail   # pipefail 必須: herdr ... | jq のパイプで herdr のエラーを埋もらせない

# キーから呼ぶと type = "shell" でバックグラウンド実行になり、エラーが画面に出ない。
# 端末につながっていないときは、エラーをログに残す
if [ ! -t 2 ]; then
  exec 2>>"$HOME/.config/herdr/tab-dev.log"
  echo "--- $(date '+%F %T') pane=${HERDR_ACTIVE_PANE_ID:-${HERDR_PANE_ID:-none}} cwd=${HERDR_ACTIVE_PANE_CWD:-$PWD} PATH=$PATH" >&2
fi
# バックグラウンド実行ではログインシェルの PATH にならないことがあるので、Homebrew を明示する
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

# shellcheck source=layout-lib.sh
. "$(dirname "$0")/layout-lib.sh"

ensure_server

src_pane="${HERDR_ACTIVE_PANE_ID:-${HERDR_PANE_ID:-}}"
if [ -n "$src_pane" ]; then
  pane_json=$("$HERDR" pane get "$src_pane")
  ws=$(printf '%s' "$pane_json" | pane_id '.result.pane.workspace_id')
  cwd="${HERDR_ACTIVE_PANE_CWD:-$(printf '%s' "$pane_json" | jq -r '.result.pane.cwd')}"
else
  # herdr の外から呼ばれた場合は、フォーカス中のワークスペースに開く
  ws=$("$HERDR" workspace list \
    | pane_id '[.result.workspaces[]? | select(.focused)][0].workspace_id')
  cwd="$PWD"
fi
cwd="${1:-$cwd}"

root=$("$HERDR" tab create --workspace "$ws" --cwd "$cwd" --focus \
  | pane_id '.result.root_pane.pane_id')
build_dev_layout "$root"
