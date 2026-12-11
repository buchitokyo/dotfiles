---
name: herdr-worktree
description: herdr の中で git worktree を作って別のワークスペースで作業を始める、または片付けるときに使う。「worktree を作って」「別ブランチで並行して進めたい」「このブランチを worktree で開いて」「worktree を消して」と頼まれたとき。
---

# herdr で worktree を作る・片付ける

herdr の中（環境変数 `HERDR_ENV=1`）で動いているときに使う。herdr の外なら、ふつうに `git worktree` を使ってよい。

## 作る

対象のリポジトリの中で次を実行する。`herdr worktree create` を直接使わないこと（1 ペインのワークスペースになり、ユーザーの開発レイアウトにならない）。

```bash
~/.config/herdr/worktree-dev.sh <branch> [base]
```

- `base` を省くと origin のデフォルトブランチ（`origin/main` など）から作る
- ブランチが既にあれば、そのブランチの worktree を開く
- 新しいワークスペース `<repo>:<branch>` が開き、左上 nvim・右上 claude・下にシェル 2 つの 4 分割になる
- 置き場所は `~/.herdr/worktrees/<repo>/<branch>`
- 作ったら、パスとワークスペース名をユーザーに伝える

worktree には commit 済みのファイルしか入らない。次のものは新しい worktree に無いので、必要ならユーザーに伝える。

- `.env` などの未追跡の設定ファイル
- terraform の `.terraform/`（`terraform init` からやり直しになる）
- `node_modules/` など

## 片付ける

ユーザーが `prefix + Alt+d` で消すのが基本。頼まれて Claude が消す場合は、消す前にワークスペース名とパスを示して確認を取ってから実行する。

```bash
herdr worktree list                               # ワークスペース ID を調べる
herdr worktree remove --workspace <workspace_id>  # 未コミットの変更があると失敗する
```

- ワークスペースが閉じ、チェックアウトが消える。ブランチは残る
- 未コミットの変更で失敗したら、`--force` を付けずにユーザーに知らせる
