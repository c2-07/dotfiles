{
  imports = [./packages.nix ./languages.nix];

  home.username = "gourav";
  home.homeDirectory = "/Users/gourav";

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
