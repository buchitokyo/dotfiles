#!/bin/bash
# git worktree を作り、herdr の新しいワークスペースを開発用の 4 分割で開く
# 左上: nvim / 右上: claude / 左下: shell / 右下: shell
#
# 使い方:
#   worktree-dev.sh BRANCH [BASE]   ブランチを指定して作る（Claude Code からもこれを使う）
#   worktree-dev.sh --prompt        ブランチ名を聞いてから作る（prefix+Shift+G のポップアップ用）
#
# - リポジトリはカレントディレクトリから判定する
# - BASE を省くと origin のデフォルトブランチ（origin/main など）から作る。無ければ HEAD
# - 置き場所は herdr の [worktrees] directory（既定 ~/.herdr/worktrees/<repo>/<branch>）
# - 片付けは prefix+Alt+d（herdr の remove_worktree）。ワークスペースを閉じて
#   チェックアウトを消す。ブランチは残る
set -euo pipefail   # pipefail 必須: herdr ... | jq のパイプで herdr のエラーを埋もらせない

# shellcheck source=layout-lib.sh
. "$(dirname "$0")/layout-lib.sh"

if [ "${1:-}" = "--prompt" ]; then
  # ポップアップは終了と同時に閉じるので、失敗したときはエラーを読めるように止める
  trap 'rc=$?; if [ $rc -ne 0 ]; then printf "\n失敗しました（Enter で閉じる）"; read -r _; fi' EXIT
  # ポップアップは開いたペインのディレクトリで起動しないので、そのペインの cwd に移る
  # （popup には HERDR_PANE_ID ではなく HERDR_ACTIVE_PANE_* が渡る。yazi-popup.sh と同じ）
  cd "${HERDR_ACTIVE_PANE_CWD:-$PWD}"
  echo "repo: $(git rev-parse --show-toplevel 2>/dev/null || echo "（git リポジトリではありません: $PWD）")"
  printf 'branch: '
  read -r BRANCH
  printf 'base (空なら origin のデフォルト): '
  read -r BASE
else
  BRANCH="${1:-}"
  BASE="${2:-}"
fi
[ -n "$BRANCH" ] || { echo "使い方: $(basename "$0") BRANCH [BASE] | --prompt" >&2; exit 1; }

REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) \
  || { echo "$(basename "$0"): git リポジトリの中で実行してください" >&2; exit 1; }
# worktree の中から呼ばれても本体のリポジトリ名にする
REPO_NAME=$(basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")")

if [ -z "$BASE" ]; then
  # rev-parse --abbrev-ref は失敗しても標準出力に書くので使わない
  BASE=$(git -C "$REPO_ROOT" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || echo HEAD)
fi

LABEL="${REPO_NAME}:${BRANCH}"

ensure_server

# 同名のワークスペースがあれば開き直すだけ
existing=$("$HERDR" workspace list \
  | jq -r --arg l "$LABEL" '.result.workspaces[]? | select(.label == $l) | .workspace_id' \
  | head -n 1)
if [ -n "$existing" ]; then
  "$HERDR" workspace focus "$existing" >/dev/null
  echo "$LABEL は開いています"
  exit 0
fi

# ブランチが既にあれば、そのブランチの worktree を開く（無ければ作る）
if git -C "$REPO_ROOT" show-ref --verify --quiet "refs/heads/$BRANCH"; then
  wt_path=$(git -C "$REPO_ROOT" worktree list --porcelain \
    | awk -v b="branch refs/heads/$BRANCH" '/^worktree /{p=substr($0,10)} $0==b{print p}')
  if [ -z "$wt_path" ]; then
    # herdr の worktree open は既存の worktree しか開けないので、git で先に作る
    wt_path="$HOME/.herdr/worktrees/$REPO_NAME/$BRANCH"
    git -C "$REPO_ROOT" worktree add "$wt_path" "$BRANCH" >&2
  fi
  out=$("$HERDR" worktree open --cwd "$REPO_ROOT" --path "$wt_path" --label "$LABEL" --focus --json)
else
  out=$("$HERDR" worktree create --cwd "$REPO_ROOT" --branch "$BRANCH" --base "$BASE" \
    --label "$LABEL" --focus --json)
fi

root=$(printf '%s' "$out" | pane_id '.result.root_pane.pane_id')
wt_dir=$(printf '%s' "$out" | jq -r '.result.root_pane.cwd')
build_dev_layout "$root"

echo "$LABEL を作りました: $wt_dir"
# commit 済みのファイルしか入らないので、未追跡の設定ファイルは手で持っていく
echo "注意: .env や .terraform/ などの未追跡ファイルは入っていません"
