#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd -P)
mode=${1:-apply}
case "$mode" in apply|--check|--dry-run) ;; *) exit 2 ;; esac
errors=0

# Back up conflicts alongside their original path. Never overwrite a backup.
link_file() {
  local src="$root/$1" dest="$HOME/$2" backup
  if [[ ! -e "$src" ]]; then
    echo "Missing source: $src" >&2
    errors=1
    return
  fi
  if [[ -L "$dest" && "$dest" -ef "$src" ]]; then return; fi
  if [[ "$mode" == --check ]]; then
    echo "Missing or incorrect link: $dest"
    errors=1
    return
  fi
  echo "Link $dest -> $src"
  if [[ -e "$dest" || -L "$dest" ]]; then
    backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    while [[ -e "$backup" || -L "$backup" ]]; do backup="$backup.1"; done
    echo "Back up $dest to $backup"
  fi
  if [[ "$mode" == --dry-run ]]; then return; fi
  mkdir -p "$(dirname "$dest")"
  if [[ -n ${backup:-} ]]; then mv "$dest" "$backup"; fi
  ln -s "$src" "$dest"
}

for item in .zshrc .tmux.conf .skignore .skrc; do link_file "$item" "$item"; done
for item in alacritty bat fastfetch fish ghostty kitty neovide nvim starship.toml yazi zed home-manager nix; do
  link_file "$item" ".config/$item"
done
# Older installations already link the entire directory.
if [[ ! "$HOME/.config/direnv" -ef "$root/direnv" ]]; then
  link_file direnv/direnv.toml .config/direnv/direnv.toml
fi
if [[ $(uname -s) == Darwin ]]; then
  link_file rectangle/RectangleConfig.json .config/rectangle/RectangleConfig.json
fi
for item in helix darwin; do
  if [[ -d "$root/$item" ]]; then link_file "$item" ".config/$item"; fi
done
exit "$errors"
