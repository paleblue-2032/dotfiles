{ pkgs, ... }:

{
  programs.niri.enable = true;
  # niri-flake 既定の niri-stable (v25.08) は 26.11 で削除された libdisplay-info_0_2 に依存するため、
  # nixpkgs 26.11 標準パッケージ (niri 26.04) を使用する
  programs.niri.package = pkgs.niri;
}
