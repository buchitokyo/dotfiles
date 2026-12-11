---
name: commit-check
description: コミット・push・PR の前に、変更の中身と秘密らしい文字列を確認し、話題ごとのコミットの案を出して了承をとってから実行する。「コミットして」「push して」「PR を作って」「コミット前に確認して」と頼まれたとき、または作業の区切りでコミットを提案するときに使う。
---

# コミット前の確認

コミット・push・PR は、ユーザーの了承をとってから行う。頼まれた範囲（リポジトリ・ファイル・push の有無）を超えない。

## 1. 状態を見る

`cd` は使わず `git -C <repo>` で実行する（cd のフックや enhancd が絡まないように）。

```bash
git -C <repo> status --short
git -C <repo> branch --show-current
git -C <repo> fetch -q && git -C <repo> rev-list --left-right --count @{u}...HEAD   # 左が origin にだけ、右が手元にだけあるコミット数
git -C <repo> diff HEAD --stat
git -C <repo> log -5 --format='%h %s'   # コミットメッセージの書き方を合わせる
```

- 確かめること
  - ステージ済み（`M ` など 1 文字目）のファイルは、ユーザーが自分でステージしたものかもしれない。勝手に外したり混ぜたりしない
  - default ブランチ（main など）に直接コミットしてよいリポジトリかどうか。業務のリポジトリはブランチを切って PR にするのが基本
  - origin が先に進んでいる（左が 1 以上）なら、push の前にそのことを伝える
- 自分が今回変えたファイルとそれ以外を分ける。それ以外は差分を読んで中身を把握する（読んでいないものの内容をメッセージに書かない）

## 2. 秘密らしい文字列を探す

`grep` は ugrep の alias のことがあり、長い正規表現で落ちるので `/usr/bin/grep` を使う。未追跡のファイルも対象にする。

```bash
R=<repo>
{ git -C $R diff HEAD; git -C $R ls-files -o --exclude-standard | sed "s|^|$R/|" | xargs cat; } \
  | /usr/bin/grep -nE 'AKIA[0-9A-Z]{16}|xox[bpa]-[0-9A-Za-z]|ghp_[A-Za-z0-9]{20}|gho_|sk-ant-|BEGIN [A-Z ]*PRIVATE KEY|AIza[0-9A-Za-z_-]{30}|(token|secret|password|api_key)["'"'"' ]*[:=] *["'"'"']?[A-Za-z0-9_\-]{12,}'
```

- 引っかかったら、値そのものか説明文かを見分ける。値ならコミットせず、ユーザーに伝える
- `.env`、`*.tfvars`、`credentials*`、`*.pem`、`settings.local.json` などが含まれていたら、中身に関わらず確認する

## 3. コミットの案を出して了承をとる

話題ごとにコミットを分け、表で見せる。

| コミット | 対象のファイル | メッセージ |
|---|---|---|

- 書き方はそのリポジトリの直近のログに合わせる（接頭辞・言語・粒度）
- 末尾に、その時点で指定されている Co-Authored-By の行を付ける
- push 先（`origin/<branch>`）と、PR を作るならタイトルと本文の要点も見せる
- 2 の結果（見つからなかった／説明文だけだった）を一言添える
- 「コミットして push して」とすでに頼まれていて、範囲がはっきりしている（対象のファイルが決まっている）なら、確認を待たずに 4 へ進んでよい。範囲を広げる・分け方に迷う・2 で何か出たときは確認する

## 4. 実行する

- 対象のファイルだけをコミットする。ほかのステージ済みのファイルを巻き込まないよう、パスを指定する

```bash
git -C <repo> add <files>              # 未追跡のファイルがあるとき
git -C <repo> commit -q -m "<message>" -- <files>
```

- push は止まったときに備えて時間を区切る

```bash
perl -e 'alarm 60; exec @ARGV' git -C <repo> push -q origin <branch>
git -C <repo> log -<n> --format='%h %s'; git -C <repo> status -sb | head -1
```

- 終わったら、コミットの hash・メッセージ・push 先と、コミットせずに残したファイルを短く報告する
