{languagePkgs, ...}: {
  home.packages = with languagePkgs; [
    nodejs              # Run JavaScript with Node.js
    rustup              # Manage Rust toolchains
    uv                  # Manage Python versions, environments and packages
  ];
}
