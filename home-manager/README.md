# Home Manager

Edit general tools in `packages.nix` and global language tools in `languages.nix`.
Use direnv with a project flake for project-specific toolchains.

Run one command from this directory to update a group and activate the full profile.

```sh
nix run .#packages   # Refresh general tools and the Home Manager package set
nix run .#languages  # Refresh Node.js, rustup and uv
```

Each command updates one nixpkgs pin in `flake.lock`. Both groups stay installed.
Rust and Python versions managed by rustup and uv are separate.

To apply local edits without refreshing either pin, run
`home-manager switch --impure --flake .#packages`. The `#languages` selector builds the same
full profile. Either switch also applies pending changes to the other group.

To update both groups and Home Manager itself, run
`nix flake update && home-manager switch --impure --flake .#packages`.

> `nix flake update` just updates the reference to the packages but doesn't update the 
packages themselves solve run `home-manager switch --impure --flake .#packages` to update it.

## Optional cleanup

After verifying the new environment, run `nix-collect-garbage --delete-older-than 7d`
to remove old generations from accessible Nix profiles and collect unused store paths.
This can affect other profiles too. Deleted generations are no longer available for rollback.
