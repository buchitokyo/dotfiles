#!/bin/bash
# herdr 開発用レイアウト（旧 tmux/dev-layout.sh）
# 左上: nvim / 右上: claude / 左下: shell / 右下: shell
#
# 使い方:
#   dev-layout.sh [DIR] [LABEL]
# herdr の外から実行した場合は、レイアウトを組んだうえでクライアントを起動する。
set -euo pipefail   # pipefail 必須: herdr ... | jq のパイプで herdr のエラーを埋もらせない

# shellcheck source=layout-lib.sh
. "$(dirname "$0")/layout-lib.sh"

DIR="${1:-$PWD}"
DIR="$(cd "$DIR" && pwd)"
LABEL="${2:-$(basename "$DIR")}"

ensure_server

# 同名ワークスペースが既にあればフォーカスするだけ（旧 has-session 相当）
existing=$("$HERDR" workspace list \
  | jq -r --arg l "$LABEL" '.result.workspaces[]? | select(.label == $l) | .workspace_id' \
  | head -n 1)

if [ -n "$existing" ]; then
  "$HERDR" workspace focus "$existing" >/dev/null
else
  root=$("$HERDR" workspace create --cwd "$DIR" --label "$LABEL" \
    | pane_id '.result.root_pane.pane_id')
  build_dev_layout "$root"
fi

# herdr の外から呼ばれた場合はクライアントにアタッチ
[ "${HERDR_ENV:-}" = "1" ] || exec "$HERDR"
