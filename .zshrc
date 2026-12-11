# ============================================
# 基本設定
# ============================================
export LANG=ja_JP.UTF-8
export ZSH_DISABLE_COMPFIX=true
export EDITOR=nvim
setopt nonomatch

# ============================================
# PATH設定
# ============================================
export PATH="$HOME/.local/bin:$PATH"
export PATH="/opt/homebrew/opt/php@7.4/bin:$PATH"
export PATH="/opt/homebrew/opt/php@7.4/sbin:$PATH"
export PATH="/opt/homebrew/Cellar/mysql@5.7/bin:$PATH"
export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
eval "$(/opt/homebrew/bin/brew shellenv)"
export PATH="/opt/homebrew/opt/libpq/bin:$PATH"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# ============================================
# 履歴設定
# ============================================
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt share_history
setopt hist_ignore_all_dups
setopt hist_ignore_space
setopt hist_reduce_blanks
setopt inc_append_history

# ============================================
# 補完設定
# ============================================
autoload -Uz compinit
compinit

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}

# ============================================
# eza (ls の代替)
# ============================================
alias ei="eza --icons --git"
alias ea="eza -a --icons --git"
alias ee="eza -aahl --icons --git"
alias et="eza -T -L 3 -a -I 'node_modules|.git|.cache' --icons"
alias eta="eza -T -a -I 'node_modules|.git|.cache' --color=always --icons | less -r"
alias ls=ei
alias la=ea
alias ll=ee
alias lt=et
alias lta=eta
alias l="clear && ls"

# Neovim
alias vim="nvim"
alias vi="nvim"

# herdr（エージェントマルチプレクサ）
alias h='herdr'
alias hs='herdr session attach'

# Claude Code 用ワークスペースを herdr 上に作って起動
alias cc='herdr-claude'
function herdr-claude() {
  local dir="${1:-$PWD}"
  if [ "${HERDR_ENV:-}" = "1" ]; then
    local pane
    pane=$(herdr workspace create --cwd "$dir" --label "claude:$(basename "$dir")" \
      | jq -r '.result.root_pane.pane_id')
    herdr pane run "$pane" "claude"
  else
    claude
  fi
}

# 開発用 herdr レイアウト（nvim + claude + shell x2）
alias dev='~/.config/herdr/dev-layout.sh'

# yazi: ファイルマネージャ (終了時にディレクトリ移動)
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# 天気予報
alias wttr='(){ curl -H "Accept-Language: ${LANG%_*}" --compressed "wttr.in/${1:-Tokyo}" }'

# cd後に自動でls（端末で使うときだけ。Claude Code などのエージェントのシェルでは動かさない）
function chpwd() {
  [[ -t 1 && -z $CLAUDECODE ]] || return 0
  eza -a --icons
}

# ============================================
# Sheldon (プラグイン) - キャッシュ版
# ============================================
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}"
sheldon_cache="$cache_dir/sheldon.zsh"
sheldon_toml="$HOME/.config/sheldon/plugins.toml"

if [[ ! -r "$sheldon_cache" || "$sheldon_toml" -nt "$sheldon_cache" ]]; then
  mkdir -p "$cache_dir"
  sheldon source > "$sheldon_cache"
fi
source "$sheldon_cache"


# ============================================
# Starship プロンプト
# ============================================
eval "$(starship init zsh)"

# ============================================
# 開発環境
# ============================================
# pyenv
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
if command -v pyenv &> /dev/null; then
  eval "$(pyenv init --path)"
  eval "$(pyenv init -)"
fi

# nodenv
if command -v nodenv &> /dev/null; then
  eval "$(nodenv init -)"
fi

# conda (miniforge)
if [ -f "$HOME/miniforge3/bin/conda" ]; then
  __conda_setup="$("$HOME/miniforge3/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
  if [ $? -eq 0 ]; then
      eval "$__conda_setup"
  else
      if [ -f "$HOME/miniforge3/etc/profile.d/conda.sh" ]; then
          . "$HOME/miniforge3/etc/profile.d/conda.sh"
      else
          export PATH="$HOME/miniforge3/bin:$PATH"
      fi
  fi
  unset __conda_setup
fi

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# 履歴
function select-history() {
  BUFFER=$(history -n -r 1 | fzf --no-sort +m)
  zle clear-screen
}

zle -N select-history
bindkey "^h" select-history

# fzf: キーバインド・補完
eval "$(fzf --zsh)"

# zoxide: スマートcd
eval "$(zoxide init zsh --cmd z)"

# Ghostty Cmd キーのエスケープシーケンスを無視（シェル上でゴミ文字防止）
for seq in "\e[112;9~" "\e[70;10~" "\e[80;10~" "\e[98;9~" "\e[47;9~" \
           "\e[96;9~" "\e[106;9~" "\e[74;10~" "\e[115;9~" "\e[122;9~" "\e[121;9~" \
           "\e[97;9~" "\e[99;9~" "\e[118;9~"; do
  bindkey -s "$seq" ""
done
