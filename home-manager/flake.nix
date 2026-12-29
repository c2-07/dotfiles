{
  description = "Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    languages.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {nixpkgs, languages, home-manager, ...}: let
    system = "aarch64-darwin";
    pkgs = nixpkgs.legacyPackages.${system};
    home = home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs.languagePkgs = languages.legacyPackages.${system};
      modules = [./home.nix];
    };

    update = group: input: {
      type = "app";
      program = toString (pkgs.writeShellScript "update-${group}" ''
        set -eu
        if [ "$#" -gt 0 ]; then
          echo "Usage: nix run .#${group} (from the Home Manager directory)"
          [ "$1" = "--help" ] && exit 0
          exit 2
        fi
        nix flake update ${input}
        exec home-manager switch --impure --flake .#${group}
      '');
    };
  in {
    # Both selectors activate the full profile so neither group gets removed.
    homeConfigurations = {
      packages = home;
      languages = home;
    };

    apps.${system} = {
      packages = update "packages" "nixpkgs";
      languages = update "languages" "languages";
    };
  };
}
