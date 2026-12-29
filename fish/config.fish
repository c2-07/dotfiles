# ENV + PATH

set -gx homebrew_no_env_hints 1
set -gx cflags "-std=c99 -wall -werror"
set -gx virtual_env_disable_prompt 1
set -gx cargo_target_dir "$home/.cargo-target"
set -gx editor nvim
set -gx LOCALSTACK_AUTH_TOKEN "ls-lEWI6575-Zuku-5595-VIfe-raLomaFE7d09"

# Skim (sk)
set -gx FZF "sk --ansi"
set -gx SKIM_DEFAULT_COMMAND "fd --type f --hidden --ignore-file ~/.skignore"
set -gx SKIM_DEFAULT_OPTIONS "--height=45% \
--layout=reverse \
--border=rounded \
--info=inline-right \
--prompt='❯ ' \
--pointer='▶' \
--marker='✓' \
--scrollbar='' \
--preview='if [ -d {} ]; then eza --tree --level=2 --color=always {}; else bat --style=numbers --color=always {}; fi' \
--preview-window='right:55%,border-left' \
--bind='ctrl-/:toggle-preview' \
--bind='ctrl-u:preview-half-page-up' \
--bind='ctrl-d:preview-half-page-down' \
--color='bg:-1,bg+:#32302f,fg:#ebdbb2,fg+:#fbf1c7,hl:#fabd2f,hl+:#fe8019,pointer:#83a598,marker:#b8bb26,prompt:#8ec07c,header:#928374'"


# NEVER call npm here
set -gx path ~/.npm-global/bin $path

function __safe_add_path
    for p in $argv
        if test -d $p
            set -g path $p $path
        end
    end
end

function __safe_alias
    if type -q $argv[2]
        alias $argv[1]="$argv[2]"
    end
end


# Binary Path (Slow)
# __safe_add_path ~/.local/bin
# __safe_add_path /opt/homebrew/bin
# __safe_add_path ~/.rustup/toolchains/stable-aarch64-apple-darwin/bin


# Binary Path (Fast)
set -gx PATH \
    ~/.npm-global/bin \
    ~/.local/bin \
    /opt/homebrew/bin \
    ~/.cargo/bin \
    ~/.rustup/toolchains/nightly-aarch64-apple-darwin/bin \
    $PATH

set -gx PATH (string split ':' $PATH | awk '!seen[$0]++')


function __init_nix --on-event fish_postexec
    functions -e __init_nix

    if test -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
        source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
    end
end


function __init_starship --on-event fish_prompt
    functions -e __init_starship

    if type -q starship
        starship init fish | source
    end
end


function z
    functions -e z

    if type -q zoxide
        zoxide init fish | source
        z $argv
    else
        echo "zoxide not installed"
    end
end


function __init_direnv --on-event fish_preexec
    functions -e __init_direnv

    if type -q direnv
        direnv hook fish | source
    end
end


function fish_greeting
    status --is-interactive; or return

    if not set -q __nanofetch_ran
        set -g __nanofetch_ran 1

        if test -x ~/.local/bin/nanofetch
            command ~/.local/bin/nanofetch
        end
    end
end


alias man="batman"
alias neo="neovide --fork"
alias fzf="sk"
alias yz=yazi
alias vi=nvim
alias reload="source ~/.config/fish/config.fish"
alias fish_config="nvim ~/.config/fish/config.fish"

if type -q eza
    alias ls='eza -l --sort=name --icons --git --group-directories-first --no-user --no-time'
    alias tree='eza --tree'
else
    alias ls="ls -lah"
end

if type -q bat
    alias cat="bat -p"
end

if type -q aria2c
    alias aget="aria2c -x 16 -s 48 -k 4M --file-allocation=falloc"
    alias agetslow='aria2c -x 8 -s 16 --enable-http-pipelining=true'
    alias ator='aria2c --enable-dht=true --enable-dht6=true --bt-max-peers=128 --seed-time=0 --seed-ratio=0.15'
    alias amag='aria2c --enable-dht=true --enable-dht6=true --bt-max-peers=128 --seed-time=0 --seed-ratio=0.15'
    alias aresume="aria2c --input-file=$HOME/.aria2/aria2.session --save-session=$HOME/.aria2/aria2.session"
end

# git
alias gs="git status"
alias gc="git commit -m"
alias gp="git push"

# navigation
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."

function backup --argument file
    if test -f "$file"
        cp "$file" "$file.bak"
    else
        echo "file not found: $file"
    end
end

function ffcompress --description "Compress video with H.264"
    if test (count $argv) -ne 1
        echo "usage: ffcompress <video>"
        return 1
    end

    set input $argv[1]

    if not test -f "$input"
        echo "file not found: $input"
        return 1
    end

    set output (string replace -r '\.[^.]+$' '_compressed.mp4' "$input")

    ffmpeg -i "$input" \
        -c:v libx264 \
        -crf 27 \
        -preset slow \
        -c:a aac \
        -b:a 96k \
        "$output"
end

function copy
    set count (count $argv)

    if test "$count" -eq 2; and test -d "$argv[1]"
        command cp -r "$argv[1]" "$argv[2]"
    else
        command cp $argv
    end
end

function r --description "compile and run source files"
    if test (count $argv) -ne 1
        echo "usage: r <source-file>"
        return 1
    end

    set file $argv[1]

    if not test -f "$file"
        echo "file not found: $file"
        return 1
    end

    set parts (string split -r -m1 . "$file")
    if test (count $parts) -ne 2
        echo "invalid filename"
        return 1
    end

    set name $parts[1]
    set ext  $parts[2]

    switch $ext
        case c
            clang "$file" -std=c11 -Wall -Wextra -O2 -o "$name"; or return
            ./"$name"; set code $status; rm -f "$name"; return $code

        case cpp cc cxx
            clang++ "$file" -std=c++20 -Wall -Wextra -O2 -o "$name"; or return
            ./"$name"; set code $status; rm -f "$name"; return $code

        case rs
            rustc "$file" -C opt-level=2 -o "$name"; or return
            ./"$name"; set code $status; rm -f "$name"; return $code

        case go
            go run "$file"
            return $status

        case java
            javac "$file"; or return
            java "$name"; set code $status; rm -f "$name.class"; return $code

        case zig
            zig run "$file"
            return $status

        case asm s
            nasm -f elf64 "$file" -o "$name.o"; or return
            ld "$name.o" -o "$name"; or return
            ./"$name"; set code $status; rm -f "$name.o" "$name"; return $code

        case '*'
            echo "unsupported language: .$ext"
            return 1
    end
end

if test (uname) = Darwin
    function develop --description "init nix flake + direnv"
        set -l template
        set -l dir .
        set -l repo "$HOME/dev/nix-templates"

        switch (count $argv)
            case 0
                set template devshell
            case 1
                set template $argv[1]
            case 2
                set dir $argv[1]
                set template $argv[2]
            case '*'
                echo 'usage: develop [directory] [template | --web]' >&2
                return 1
        end

        if test "$template" = --web
            set template web
        end
        set -l source "github:c2-07/nix-templates#$template"
        if test "$template" = web
            set source "$repo#web"
        end

        if not test -d "$dir"
            echo "directory '$dir' does not exist"
            return 1
        end

        pushd "$dir" >/dev/null; or return 1

        if test -e flake.nix
            echo "flake.nix already exists — aborting"
            popd >/dev/null
            return 1
        end

        if not nix flake init -t "$source"
            popd >/dev/null
            return 1
        end

        set -l result 0
        if not test -e .envrc
            if test "$template" = web
                cp "$repo/templates/web.envrc" .envrc; or set result 1
            else
                echo "use flake" > .envrc; or set result 1
            end
            if test $result = 0
                direnv allow; or set result 1
            end
        else
            echo ".envrc already exists — not touching it"
        end

        popd >/dev/null
        return $result
    end
end

# Added by Antigravity
fish_add_path /Users/gourav/.antigravity/antigravity/bin

# opencode
fish_add_path /Users/gourav/.opencode/bin

# Include macOS default man paths for Nix man
set -gx MANPATH $MANPATH (/usr/bin/manpath)

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :

# Added by Antigravity CLI installer
set -gx PATH "/Users/gourav/.local/bin" $PATH

# pnpm
set -gx PNPM_HOME '/Users/gourav/Library/pnpm'
if test "$PATH[1]" != "$PNPM_HOME/bin"
  set -gx PATH "$PNPM_HOME/bin" $PATH
end
# pnpm end

# nvm
set -gx NVM_DIR /Users/gourav/.nvm

function nvm
    if test -s /opt/homebrew/opt/nvm/nvm.sh
        bass source /opt/homebrew/opt/nvm/nvm.sh --no-use ';' nvm $argv
    else
        echo "nvm not installed at /opt/homebrew/opt/nvm/nvm.sh"
        return 1
    end
end
# nvm end
