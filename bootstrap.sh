#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd -P)
cd "$root"
export PATH="/opt/homebrew/bin:$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:$PATH"
export USER="$(id -un)"
scope=all
mode=apply
errors=0
usage() {
  echo "Usage: ./bootstrap.sh [--brew|--nix|--dotfiles|--macos] [--dry-run|--check]"
}
for arg in "$@"; do
  case "$arg" in
    --brew|--nix|--dotfiles|--macos)
      [[ $scope == all ]] || { usage; exit 2; }
      scope=${arg#--} ;;
    --check|--dry-run)
      [[ $mode == apply ]] || { usage; exit 2; }
      mode=$arg ;;
    -h|--help) usage; exit 0 ;;
    *) usage; exit 2 ;;
  esac
done
selected() { [[ $scope == all || $scope == "$1" ]]; }
missing() { echo "Missing or incorrect: $*" >&2; errors=1; }
have() { command -v "$1" >/dev/null 2>&1; }
if [[ $(uname -s) != Darwin || $(uname -m) != arm64 ]]; then
  echo "Requires an Apple Silicon Mac running a native shell." >&2
  exit 1
fi
if [[ $mode == apply && $EUID == 0 ]]; then echo "Run as your login user." >&2; exit 1; fi

# Only fetch installers when the tool is absent.
ensure_brew() {
  if have brew; then return; fi
  local installer
  installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
  /bin/bash -c "$installer"
  have brew || { echo "Homebrew installation failed" >&2; exit 1; }
}
if selected brew; then
  if [[ ! -f Brewfile ]]; then
    echo 'Skipping Homebrew bundle (no Brewfile).'
  elif [[ $mode == --dry-run ]]; then
    echo 'Ensure Homebrew and install missing Brewfile entries.'
  elif [[ $mode == --check ]]; then
    have brew && HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file="$root/Brewfile" || missing Brewfile
  else
    ensure_brew
    brew bundle --file="$root/Brewfile" --no-upgrade
  fi
fi

if selected dotfiles; then
  if [[ $mode == --check ]]; then
    bash ./install.sh --check || errors=1
  else
    bash ./install.sh "$mode"
  fi
fi

if selected nix; then
  if [[ $mode == --dry-run ]]; then
    echo 'Ensure Nix, build the locked Home Manager profile and activate it.'
  elif [[ $mode == --check ]]; then
    for tool in home-manager fish nvim node rustup uv direnv starship; do
      [[ -x "$HOME/.nix-profile/bin/$tool" ]] || missing "$tool in Nix profile"
    done
    have nix || missing nix
  else
    if ! have nix; then
      installer=$(curl -fsSL https://nixos.org/nix/install)
      /bin/sh -c "$installer" sh --daemon
    fi
    if [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
      set +u
      source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
      set -u
    fi
    # The pinned activation package installs Home Manager itself.
    generation=$(nix --extra-experimental-features 'nix-command flakes' build \
      --no-update-lock-file --impure --no-link --print-out-paths \
      ./home-manager#homeConfigurations.packages.activationPackage)
    if [[ ! "$generation" -ef "$HOME/.local/state/nix/profiles/home-manager" || ! -x "$HOME/.nix-profile/bin/home-manager" ]]; then
      "$generation/activate"
    fi
  fi
fi

if selected macos; then
  if [[ ! -f macospref.json ]]; then
    echo 'Skipping macOS preferences (no macospref.json).'
  elif [[ $mode == --dry-run ]]; then
    echo 'Ensure macprefs and apply macospref.json.'
  elif [[ $mode == --check ]]; then
    have macprefs && macprefs validate --config "$root/macospref.json" || missing "macprefs or macospref.json"
  else
    if ! have macprefs; then
      ensure_brew
      brew install jmcombs/macprefs/macprefs
    fi
    macprefs apply --config "$root/macospref.json"
  fi
fi

if [[ $scope == all ]]; then
  if [[ $mode == --dry-run ]]; then
    echo 'Set login shell to /bin/zsh if needed and verify setup.'
  elif [[ $mode == --check ]]; then
    [[ $(dscl . -read "/Users/$USER" UserShell) == 'UserShell: /bin/zsh' ]] || missing '/bin/zsh login shell'
    zsh -n "$root/.zshrc" || missing 'valid .zshrc'
    if have fish; then fish -n "$root/fish/config.fish" || missing 'valid Fish config'; fi
  else
    current=$(dscl . -read "/Users/$USER" UserShell)
    if [[ $current != 'UserShell: /bin/zsh' ]]; then chsh -s /bin/zsh; fi
    exec /bin/bash "$root/bootstrap.sh" --check
  fi
fi
if [[ $mode == --check && $errors == 0 ]]; then echo 'Checks passed.'; fi
exit "$errors"
