# Apple Silicon Mac setup

Install the Command Line Tools with `xcode-select --install` and wait for installation to finish. Then run as your regular login user.

```sh
git clone https://github.com/c2-07/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./bootstrap.sh
```

The full setup links the dotfiles, installs Nix if needed, builds the locked Home Manager profile, selects macOS Zsh as your login shell and checks the result. Installers and shell changes can request authentication. Open a new terminal afterwards. Zinit downloads its plugins on first Zsh startup.

| Command | Purpose |
| --- | --- |
| `./bootstrap.sh --dry-run` | Preview without installing or linking |
| `./bootstrap.sh --check` | Inspect links, essential tools, shell syntax and login shell |
| `./bootstrap.sh --dotfiles` | Link configurations and back up conflicting destinations |
| `./bootstrap.sh --nix` | Install Nix and activate the pinned profile |
| `./bootstrap.sh --brew` | Install Homebrew and missing Brewfile entries if a Brewfile exists |
| `./bootstrap.sh --macos` | Install macprefs and review preferences if macospref.json exists |

Combine one component with `--check` or `--dry-run`. Checks exit nonzero on missing requirements. Existing correct links are reused. Restore conflicting files from the timestamped backups beside them. Rerun after fixing any interrupted step.

## Local choices

- Both optional manifests are absent by default. Place them at the repository root to enable them. Keep CLI tools in Nix and use Homebrew for GUI apps and Mac-specific extras. Avoid duplicating packages in both.
- Home Manager reads the login account and home directory during impure evaluation. The package versions stay pinned. See [package updates](home-manager/README.md).
- Fish reads the optional LocalStack token from the login Keychain under service `mazino.LOCALSTACK_AUTH_TOKEN` and your account name. On a new Mac, add a generic password in Keychain Access with those details. Never commit the token. Rotate any previously committed token through LocalStack.
- The bootstrap does not migrate personal files, SSH keys, application sign-ins or project-specific runtimes.

## Terminal prompts

Fish and Zsh draw the status arrow immediately and fill in the Starship right prompt when Git finishes. A new command or directory change invalidates the previous result. The shell still waits for direnv to set up project variables.

For a session with synchronous rendering, run `env DOTFILES_SYNC_PROMPT=1 fish` or `env DOTFILES_SYNC_PROMPT=1 zsh`. Exit that shell to return to the normal behavior.
