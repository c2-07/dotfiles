# Keep environment setup cheap for scripts and subshells.
set -gx HOMEBREW_NO_ENV_HINTS 1
set -gx CFLAGS "-std=c99 -Wall -Werror"
set -gx VIRTUAL_ENV_DISABLE_PROMPT 1
set -gx CARGO_TARGET_DIR "$HOME/.cargo-target"
set -gx EDITOR nvim
set -gx PNPM_HOME "$HOME/Library/pnpm"
set -gx NVM_DIR "$HOME/.nvm"

if not set -q __ETC_PROFILE_NIX_SOURCED; and test -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
    source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
end
if test -r ~/.orbstack/shell/init2.fish
    source ~/.orbstack/shell/init2.fish
end

# Keep the first occurrence, including paths inherited from a project shell.
begin
    set -l paths
    for dir in "$PNPM_HOME/bin" ~/.local/bin ~/.npm-global/bin /opt/homebrew/bin ~/.cargo/bin \
            ~/.rustup/toolchains/nightly-aarch64-apple-darwin/bin $PATH \
            ~/.opencode/bin ~/.antigravity/antigravity/bin
        contains -- "$dir" $paths; or set -a paths "$dir"
    end
    set -gx PATH $paths
end

# An empty MANPATH component includes the system defaults.
if set -q MANPATH; and not contains -- "" $MANPATH
    set -gxa MANPATH ""
end

# Use the local Keychain unless the parent process supplied a token.
if not set -q LOCALSTACK_AUTH_TOKEN; and type -q security
    if set -l token (security find-generic-password -a "$USER" -s mazino.LOCALSTACK_AUTH_TOKEN -w 2>/dev/null)
        set -gx LOCALSTACK_AUTH_TOKEN "$token"
    end
end

# Skim (sk) or native fzf.
set -gx FZF "fzf --ansi"
type -q sk; and set -gx FZF "sk --ansi"
set -gx SKIM_DEFAULT_COMMAND "fd --threads 4 --type f --hidden --ignore-file ~/.skignore"
set -gx FZF_DEFAULT_COMMAND "$SKIM_DEFAULT_COMMAND"
set -gx SKIM_DEFAULT_OPTIONS "--height=45% \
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


# The left prompt only needs status and mode. Render it without a subprocess.
if status is-interactive; and type -q starship
    set -gx STARSHIP_SHELL fish
    function fish_mode_prompt
    end

    function fish_prompt
        set -l result $status
        set -l color green
        set -l arrow ➜
        if test "$fish_bind_mode" = default; and contains -- "$fish_key_bindings" fish_vi_key_bindings fish_hybrid_key_bindings
            set color blue
            set arrow ❮
        else if test $result -ne 0
            set color red
        end
        printf '\n%s%s%s ' (set_color --bold $color) $arrow (set_color normal)
    end

    # Start one render per command. A repaint reuses the completed result.
    function __right_reset --on-event fish_prompt --on-event fish_preexec --on-event fish_cancel --on-variable PWD
        set -e __right_text
        set -e __right_requested
        if set -q __right_pid
            set -g __right_obsolete 1
        end
    end

    # Don't let a pending render trigger Fish's active-jobs exit warning.
    function __right_drain
        if set -q __right_pid
            set -e __right_requested
            set -g __right_obsolete 1
            wait $__right_pid 2>/dev/null
        end
    end

    function __right_before_job_control --on-event fish_preexec
        if set -q __right_pid; and string match -qr '^\s*(exit|exec|jobs|fg|bg|wait|disown)(\s|$)' -- "$argv[1]"
            __right_drain
        end
    end

    function __right_exit
        if test -z "$(commandline)"
            __right_drain
        end
        commandline -f delete-or-exit
    end

    function __right_bind --on-event fish_prompt
        functions -e __right_bind
        if test "$DOTFILES_SYNC_PROMPT" != 1; and test "$(bind --preset ctrl-d 2>/dev/null)" = 'bind --preset ctrl-d delete-or-exit'
            bind --preset ctrl-d __right_exit
        end
    end

    function __right_cleanup --on-event fish_exit
        if set -q __right_file[1]
            command rm -f -- "$__right_file"
        end
    end

    function fish_right_prompt
        if set -q __right_text
            printf %s "$__right_text"
            return
        end
        set -g __right_requested 1
        set -q __right_pid; and return

        # Bypass Apple's Git launcher for prompt discovery only.
        if test "$(command -s git)" = /usr/bin/git; and test -x /Library/Developer/CommandLineTools/usr/bin/git; and not set -q DEVELOPER_DIR
            set -fx PATH /Library/Developer/CommandLineTools/usr/bin $PATH
        end
        if not set -q __right_file; and test "$DOTFILES_SYNC_PROMPT" != 1; and isatty stdin
            set -g __right_file (mktemp -t fish-prompt 2>/dev/null)
        end
        if test "$DOTFILES_SYNC_PROMPT" = 1; or not set -q __right_file[1]; or not test -w "$__right_file"
            command starship prompt --right --terminal-width="$COLUMNS"
            return
        end

        # Leave the user's most recent background job available to $last_pid.
        set -l previous_pid $last_pid
        command starship prompt --right --terminal-width="$COLUMNS" </dev/null >"$__right_file" 2>/dev/null &
        set -g __right_pid $last_pid
        if set -q previous_pid[1]
            set -g last_pid $previous_pid
        else
            set -eg last_pid
        end
        function __right_done --on-process-exit $__right_pid
            functions -e __right_done
            set -e __right_pid
            if not set -q __right_obsolete
                if test "$argv[3]" = 0
                    read -z -g __right_text < "$__right_file"; or set -g DOTFILES_SYNC_PROMPT 1
                else
                    set -g DOTFILES_SYNC_PROMPT 1
                end
            end
            set -e __right_obsolete
            if set -q __right_requested
                commandline -f repaint
            end
        end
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


type -q batman; and alias man="batman"
alias neo="neovide --fork"
type -q sk; and alias fzf="sk"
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

if test -d /System/Library/CoreServices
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

function nvm
    if test -s /opt/homebrew/opt/nvm/nvm.sh
        bass source /opt/homebrew/opt/nvm/nvm.sh --no-use ';' nvm $argv
    else
        echo "nvm not installed at /opt/homebrew/opt/nvm/nvm.sh"
        return 1
    end
end
