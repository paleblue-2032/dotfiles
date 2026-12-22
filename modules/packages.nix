{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # Emacs 本体は home/emacs.nix の programs.emacs (emacs-pgtk) に一本化
    # emacs
    gcc
    cmake
    ninja    
    pkg-config
    wtype
    git
    github-cli
    vim
    go
    rustc
    cargo
    rustfmt
    clippy
    dotnet-sdk_8
    android-tools
    usbutils
    xwayland-satellite
    fastfetch
    cpufetch
    python3
    typst
    poppler-utils
    sl
    
  ];
}
