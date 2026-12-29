{
  imports = [./packages.nix ./languages.nix];

  # Resolve the account on the Mac running the activation.
  home.username = builtins.getEnv "USER";
  home.homeDirectory = builtins.getEnv "HOME";

  home.stateVersion = "26.11";
  home.enableNixpkgsReleaseCheck = false;

  targets.darwin.copyApps.enable = false;

  programs.home-manager.enable = true;       # Manage the Home Manager CLI

  programs.direnv.enable = true;             # Load project environments on directory changes
  programs.direnv.nix-direnv.enable = true;  # Cache Nix development environments

  programs.fish.enable = false;
  programs.zsh.enable = false;
  programs.bash.enable = false;
}
