##### CORE #####
setopt PROMPT_SUBST
if [[ -z ${_zsh_initialized:-} ]]; then
  [[ -d ~/.cache/zsh ]] || mkdir -p ~/.cache/zsh
  # Mirror brew shellenv on Apple Silicon without launching brew.
  if [[ -x /opt/homebrew/bin/brew ]]; then
    export HOMEBREW_PREFIX=/opt/homebrew HOMEBREW_CELLAR=/opt/homebrew/Cellar
    export HOMEBREW_REPOSITORY=/opt/homebrew
    typeset -gU fpath path
    fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
    path=(/opt/homebrew/bin /opt/homebrew/sbin $path)
    [[ $INFOPATH == /opt/homebrew/share/info:* ]] || export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
  fi

  # Recompile only when the completion dump changes.
  autoload -Uz compinit
  _dump=~/.cache/zsh/zcompdump-$ZSH_VERSION
  compinit -C -d "$_dump"
  if [[ -f $_dump && ( ! -f $_dump.zwc || $_dump -nt $_dump.zwc ) ]]; then
    zcompile -R "$_dump"
  fi
  unset _dump

  # Nix
  [[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]] \
    && source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

  ##### ZINIT #####
  ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
  [[ -d $ZINIT_HOME ]] || command git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
  [[ -r $ZINIT_HOME/zinit.zsh ]] && source "$ZINIT_HOME/zinit.zsh"

  # nanofetch
  [[ -x ~/.local/bin/nanofetch ]] && ~/.local/bin/nanofetch

  ##### PROMPT (STARSHIP) #####
  if (( $+commands[starship] )); then
    # Native status arrow on the left, live Starship modules on the right.
    export STARSHIP_SHELL=zsh
    PROMPT=$'\n''%(?.%B%F{green}➜.%B%F{red}➜)%f%b '
    function _dotfiles_right_prompt {
      if [[ $commands[git] == /usr/bin/git && -z $DEVELOPER_DIR && -x /Library/Developer/CommandLineTools/usr/bin/git ]]; then
        local -x PATH="/Library/Developer/CommandLineTools/usr/bin:$PATH"
      fi
      command starship prompt --right --terminal-width="$COLUMNS"
    }
    # A single outstanding pipe keeps slow Git scans from piling up.
    function _right_close {
      if [[ -n $_right_fd ]]; then
        zle -F "$_right_fd"
        exec {_right_fd}<&-
        unset _right_fd
      fi
    }

    function _right_ready {
      local line
      IFS= read -r -u "$1" line || line=""
      _right_close
      if [[ $_right_started != $_right_generation || $_right_dir != "$PWD" ]]; then
        _right_start
        return
      fi
      if [[ -n $line ]]; then
        _right_text=$line
      else
        RPROMPT='$(_dotfiles_right_prompt)'
      fi
      zle reset-prompt
    }

    function _right_start {
      typeset -g _right_started=$_right_generation _right_dir=$PWD
      exec {_right_fd}< <(_dotfiles_right_prompt </dev/null 2>/dev/null; print) || {
        RPROMPT='$(_dotfiles_right_prompt)'
        return
      }
      if ! zle -F "$_right_fd" _right_ready; then
        exec {_right_fd}<&-
        unset _right_fd
        RPROMPT='$(_dotfiles_right_prompt)'
      fi
    }

    function _right_refresh {
      if [[ $DOTFILES_SYNC_PROMPT == 1 || ! -o zle ]]; then
        RPROMPT='$(_dotfiles_right_prompt)'
        return
      fi
      (( ++_right_generation ))
      _right_text=''
      RPROMPT='${_right_text}'
      [[ -n $_right_fd ]] || _right_start
    }
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd _right_refresh
    add-zsh-hook zshexit _right_close
  fi

  ##### PLUGINS (LAZY) #####
  if (( $+functions[zinit] )); then
    zinit ice wait lucid
    zinit light zsh-users/zsh-autosuggestions

    zinit ice wait lucid
    zinit light zsh-users/zsh-syntax-highlighting

    zinit ice wait lucid
    zinit light zsh-users/zsh-completions

    # must load after compinit
    zinit ice wait lucid
    zinit light Aloxaf/fzf-tab

    ##### OMZ SNIPPETS (ONLY ESSENTIALS) #####
    # The Git plugin can cache its version check for a real executable.
    if [[ $commands[git] == /usr/bin/git && -z $DEVELOPER_DIR && -x /Library/Developer/CommandLineTools/usr/bin/git ]]; then
      ZSH_CACHE_DIR="$HOME/.cache/zsh" PATH="/Library/Developer/CommandLineTools/usr/bin:$PATH" zinit snippet OMZP::git
    else
      ZSH_CACHE_DIR="$HOME/.cache/zsh" zinit snippet OMZP::git
    fi
    zinit snippet OMZP::sudo
    zinit snippet OMZP::command-not-found
    zinit cdreplay -q
  fi
fi

##### KEYBINDINGS #####
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

##### HISTORY #####
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000

setopt SHARE_HISTORY
setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_VERIFY
setopt BANG_HIST

##### COMPLETION UX #####
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':fzf-tab:*' fzf-command fzf
zstyle ':fzf-tab:complete:*' fzf-preview 'ls --color=auto $realpath'

##### ENV #####
export EDITOR=nvim
export HOMEBREW_NO_ENV_HINTS=1
export VIRTUAL_ENV_DISABLE_PROMPT=1
export CARGO_TARGET_DIR="$HOME/.cargo-target"
# File search defaults: skip node_modules, .git, build dirs (shared with fish/skim)
export FZF_DEFAULT_COMMAND="fd --threads 4 --type f --hidden --ignore-file $HOME/.skignore"
export SKIM_DEFAULT_COMMAND="$FZF_DEFAULT_COMMAND"
export SKIM_DEFAULT_OPTIONS="--height=45% \
--layout=reverse \
--border=rounded \
--info=inline-right \
--prompt='❯ ' \
--pointer='▶' \
--marker='✓' \
--scrollbar='' \
--preview='if [ -d {} ]; then eza --tree --level=2 --color=always {}; else bat --line-range=:500 --style=numbers --color=always {}; fi' \
--preview-window='right:55%,border-left' \
--bind='ctrl-/:toggle-preview' \
--bind='ctrl-u:preview-half-page-up' \
--bind='ctrl-d:preview-half-page-down' \
--color='bg:-1,bg+:#32302f,fg:#ebdbb2,fg+:#fbf1c7,hl:#fabd2f,hl+:#fe8019,pointer:#83a598,marker:#b8bb26,prompt:#8ec07c,header:#928374'"
export CFLAGS="-std=c99 -Wall -Werror"
export CXXFLAGS="-Wall"

##### PATH #####
export PNPM_HOME="$HOME/Library/pnpm"
export NVM_DIR="$HOME/.nvm"
if [[ -z ${_zsh_initialized:-} && -r ~/.orbstack/shell/init.zsh ]]; then
  source ~/.orbstack/shell/init.zsh
fi
typeset -gU path manpath
path=(
  "$PNPM_HOME/bin" ~/.local/bin ~/.npm-global/bin /opt/homebrew/bin
  ~/.cargo/bin ~/.rustup/toolchains/nightly-aarch64-apple-darwin/bin
  ~/.opencode/bin ~/.antigravity/antigravity/bin
  "${path[@]}"
)
if [[ -z ${_zsh_initialized:-} ]]; then
  # Empty MANPATH entry asks man to resolve defaults on demand.
  [[ -z $MANPATH || :$MANPATH: == *::* ]] || export MANPATH="$MANPATH:"
  ##### TOOLS #####
  # Source the installed fzf scripts directly when Homebrew provides them.
  if [[ $commands[fzf] == /opt/homebrew/bin/fzf && -r /opt/homebrew/opt/fzf/shell/key-bindings.zsh && -r /opt/homebrew/opt/fzf/shell/completion.zsh ]]; then
    source /opt/homebrew/opt/fzf/shell/completion.zsh
    source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
  elif (( $+commands[fzf] )); then
    eval "$(fzf --zsh)"
  fi

  # Nix store paths change with each tool upgrade. Cache only generated hook code.
  function _dotfiles_hook {
    local exe=$commands[$1] script
    [[ -n $exe ]] || return 0
    if [[ ${exe:A} != /nix/store/* ]]; then
      eval "$("$@")"
      return
    fi
    local store=${exe:A:h:h:t}
    script="$HOME/.cache/zsh/$store-$1.zsh"
    if [[ ! -s $script ]]; then
      if ! (umask 077; "$@" > "$script.$$" && mv -f "$script.$$" "$script"); then
        eval "$("$@")"
        return
      fi
    fi
    source "$script"
  }
  _dotfiles_hook zoxide init zsh
  _dotfiles_hook direnv hook zsh
  unfunction _dotfiles_hook
  typeset -g _zsh_initialized=1
fi

##### ALIASES #####
alias reload='source ~/.zshrc'
alias zshrc='nvim ~/.zshrc'
alias vi=nvim
alias g=git
alias gs='git status'
alias gc='git commit -m'
alias gp='git push'
alias c=clear

##### FILE LISTING #####
if command -v eza >/dev/null; then
  alias ls='eza -l --sort=name --icons --git --group-directories-first --no-user --no-time'
  alias tree='eza --tree'
  alias la='eza -la --group-directories-first'
  alias ll='eza -l --group-directories-first'
  alias lt='eza -aT'
  alias ldot='eza -a --ignore-glob="[!.]*"'
else
  alias ls='ls -lah'
fi

##### SEARCH / VIEW #####
command -v bat >/dev/null && alias cat='bat -p'
command -v rg  >/dev/null && alias grep=rg
command -v fd  >/dev/null && alias find=fd

# Prefer Skim for interactive searches when installed.
if (( $+commands[sk] )); then
  export FZF="sk --ansi"
  alias fzf=sk
elif (( $+commands[fzf] )); then
  export FZF="fzf --ansi"
  export FZF_DEFAULT_OPTS="$SKIM_DEFAULT_OPTIONS"
fi
(( $+commands[batman] )) && alias man=batman
alias neo='neovide --fork'
alias yz=yazi
alias fish_config='nvim ~/.config/fish/config.fish'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# Parallel downloads, torrents and session recovery.
if (( $+commands[aria2c] )); then
  alias aget='aria2c -x 16 -s 48 -k 4M --file-allocation=falloc'
  alias agetslow='aria2c -x 8 -s 16 --enable-http-pipelining=true'
  alias ator='aria2c --enable-dht=true --enable-dht6=true --bt-max-peers=128 --seed-time=0 --seed-ratio=0.15'
  alias amag="$aliases[ator]"
  alias aresume='aria2c --input-file="$HOME/.aria2/aria2.session" --save-session="$HOME/.aria2/aria2.session"'
fi

# Load NVM on first use without changing the default Node runtime.
if (( ! $+functions[nvm] )); then
  function nvm {
    local script=/opt/homebrew/opt/nvm/nvm.sh
    [[ -s $script ]] || { print -u2 "Missing $script"; return 1; }
    unfunction nvm
    source "$script" --no-use || return 1
    nvm "$@"
  }
fi

# Back up a file beside the original.
function backup {
  [[ $# == 1 && -f $1 ]] || { print -u2 'Usage: backup <file>'; return 1; }
  command cp -- "$1" "$1.bak"
}

# Automatically recurse for directory copies.
function copy {
  if [[ $# == 2 && -d $1 ]]; then
    command cp -R -- "$1" "$2"
  else
    command cp "$@"
  fi
}

# H.264 presets shared by both Fish-compatible video commands.
function _compress_h264 {
  local preset=$1
  shift
  [[ $# == 1 && -f $1 ]] || { print -u2 "Usage: $preset <video>"; return 1; }
  local output="${1:r}_compressed.mp4" quality=27 speed=slow audio=96k
  if [[ $preset == compress_video ]]; then
    quality=28 speed=medium audio=128k
    [[ $1 == *.mp4 ]] || output="${1:r}.mp4"
  fi
  ffmpeg -i "$1" -c:v libx264 -crf "$quality" -preset "$speed" -c:a aac -b:a "$audio" "$output"
}
function ffcompress { _compress_h264 ffcompress "$@"; }
function compress_video { _compress_h264 compress_video "$@"; }

# Compile and run a single source file. Keep generated files isolated.
function r {
  emulate -L zsh
  [[ $# == 1 && -f $1 ]] || { print -u2 'Usage: r <source-file>'; return 1; }
  local file=${1:a} tmp
  tmp=$(mktemp -d) || return 1
  {
    case ${file:e} in
      c) clang "$file" -std=c11 -Wall -Wextra -O2 -o "$tmp/run" ;;
      cpp|cc|cxx) clang++ "$file" -std=c++20 -Wall -Wextra -O2 -o "$tmp/run" ;;
      rs) rustc "$file" -C opt-level=2 -o "$tmp/run" ;;
      go) go run "$file"; return $? ;;
      java) javac -d "$tmp" "$file" && java -cp "$tmp" "${file:t:r}"; return $? ;;
      zig) zig run "$file"; return $? ;;
      asm|s) nasm -f elf64 "$file" -o "$tmp/run.o" && ld "$tmp/run.o" -o "$tmp/run" ;;
      *) print -u2 "Unsupported source: $file"; return 1 ;;
    esac || return $?
    "$tmp/run"
  } always {
    command rm -rf -- "$tmp"
  }
}

# Initialize a Nix project in a subshell to preserve the caller's directory.
function develop () (
  local dir=. template=devshell repo="$HOME/dev/nix-templates" src
  case $# in
    0) ;;
    1) template=$1 ;;
    2) dir=$1; template=$2 ;;
    *) print -u2 'Usage: develop [directory] [template | --web]'; return 1 ;;
  esac
  [[ $template == --web ]] && template=web
  src="github:c2-07/nix-templates#$template"
  [[ $template == web ]] && src="$repo#web"
  builtin cd -- "$dir" || return 1
  [[ ! -e flake.nix ]] || { print -u2 'flake.nix already exists'; return 1; }
  nix flake init -t "$src" || return 1
  [[ ! -e .envrc && ! -L .envrc ]] || { print 'Keeping existing .envrc'; return 0; }
  if [[ $template == web ]]; then
    command cp "$repo/templates/web.envrc" .envrc || return 1
  else
    print 'use flake' > .envrc || return 1
  fi
  direnv allow
)

# Share Fish's macOS Keychain namespace. List names only.
function keychain {
  local service="mazino.$2" answer
  case $1 in
    add|get|delete)
      [[ -n $2 && ( ( $1 == add && $# == 3 ) || ( $1 != add && $# == 2 ) ) ]] ||
        { keychain --help >&2; return 1; }
      if [[ $1 == get ]]; then
        security find-generic-password -a "$USER" -s "$service" -w
        return $?
      fi
      if security find-generic-password -a "$USER" -s "$service" >/dev/null 2>&1; then
        read -r "answer?Change existing entry '$2' ($1)? [y/N] " || return 1
        [[ ${answer:l} == y || ${answer:l} == yes ]] || return 1
      elif [[ $1 == delete ]]; then
        print -u2 "Key not found: $2"
        return 1
      fi
      if [[ $1 == add ]]; then
        security add-generic-password -a "$USER" -s "$service" -w "$3" -U
      else
        security delete-generic-password -a "$USER" -s "$service"
      fi ;;
    list)
      security dump-keychain | sed -nE 's/^.*"svce"<blob> *= *"mazino\.([^"]+)".*$/\1/p' | sort -u ;;
    ''|-h|--help) print 'Usage: keychain add KEY VALUE | get KEY | delete KEY | list' ;;
    *) keychain --help >&2; return 1 ;;
  esac
}
