{pkgs, ...}: {
  home.packages = with pkgs; [
    # core
    aria2               # Download files and torrents
    dust                # Show disk usage by directory
    eza                 # List files with icons and Git status
    just                # Run project tasks from a justfile
    fd                  # Find files by name
    gh                  # Manage GitHub repos and pull requests
    ripgrep             # Search file contents with rg
    zoxide              # Jump to frequently used directories
    glow                # Read Markdown in the terminal
    tealdeer            # Look up tldr command examples
    bat                 # View files with syntax highlighting
    bat-extras.batdiff  # Highlight file differences
    bat-extras.batgrep  # Highlight search matches with context
    bat-extras.batpipe  # Preview piped content with bat

    # dev
    fish                # Interactive shell
    neovim              # Terminal text editor
    neovide             # Graphical frontend for Neovim
    hyperfine           # Benchmark shell commands
    silicon             # Create images of code snippets

    # networking
    mosh                # Keep remote sessions alive across network changes
    iperf3              # Measure network throughput

    # media / files
    ffmpeg              # Convert audio and video
    gallery-dl          # Download online image galleries
    mdcat               # Render Markdown with inline images
    yazi                # Terminal file manager

    # git
    delta               # Highlight Git diffs
    git-filter-repo     # Rewrite Git history
    jujutsu             # Manage version control with jj

    # utilities
    parallel            # Run jobs concurrently

    # shell
    starship            # Customizable shell prompt
  ];
}
