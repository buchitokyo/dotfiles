#!/bin/bash
# herdr のレイアウト用の共通関数（dev-layout.sh と worktree-dev.sh から source する）
#
# 使う側で set -euo pipefail を有効にしておくこと。
# pipefail が無いと herdr ... | jq のパイプで herdr のエラーが埋もれる。

HERDR="${HERDR_BIN_PATH:-herdr}"

command -v jq >/dev/null || { echo "$(basename "$0"): jq が必要です" >&2; exit 1; }

# ID を取り出しつつ、空や null なら即エラーにする
pane_id() {
  local id
  id=$(jq -r "$1")
  [ -n "$id" ] && [ "$id" != "null" ] || { echo "$(basename "$0"): id を取得できません ($1)" >&2; return 1; }
  printf '%s' "$id"
}

# ソケット API を使うにはサーバが必要。herdr の外から実行された場合は起動していない
# ことがある。
#
# 判定に `herdr status server` は使わない。あれは常に exit 0 を返すうえ、サーバが
# ビジーなときは稼働中でも "not running" を返す（偽陰性）。実際の API 呼び出しの
# 終了コード（疎通 0 / 不通 1）で判定するのが確実。
api_reachable() {
  "$HERDR" workspace list >/dev/null 2>&1
}

ensure_server() {
  api_reachable && return 0
  # nohup + disown でスクリプトのプロセスグループから切り離す。
  # そうしないとスクリプト終了時にサーバが巻き込まれ、作成直後のレイアウトが失われる。
  nohup "$HERDR" server >/dev/null 2>&1 &
  disown || true
  for _ in $(seq 1 50); do
    api_reachable && return 0
    sleep 0.2
  done
  echo "$(basename "$0"): herdr server に接続できません" >&2
  return 1
}

# 1 ペインだけのワークスペースを 4 分割にする
# 左上: nvim / 右上: claude / 左下: shell / 右下: shell
build_dev_layout() {
  local root="$1" cc
  # 右上: claude（左列を 60% に）
  cc=$("$HERDR" pane split "$root" --direction right --ratio 0.6 --no-focus \
    | pane_id '.result.pane.pane_id')
  # 左下 / 右下: shell（上段を 70% に）
  "$HERDR" pane split "$root" --direction down --ratio 0.7 --no-focus >/dev/null
  "$HERDR" pane split "$cc"   --direction down --ratio 0.7 --no-focus >/dev/null

  # シェルの起動を待ってからコマンドを流す
  sleep 1
  "$HERDR" pane run "$root" "nvim ."
  "$HERDR" pane run "$cc"   "claude"
  # --no-focus で分割したので、フォーカスは左上（nvim）に残っている
}
