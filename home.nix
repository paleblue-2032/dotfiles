{ ... }:

{
  imports = [
    ./home/packages.nix
    ./home/programs.nix
    ./home/zsh.nix
    ./home/conky.nix
    ./home/floorp.nix
    ./home/gnome.nix
    ./home/ime.nix
    ./home/mcp-auth-proxy.nix
    ./home/niri.nix
    ./home/noctalia.nix
    ./home/wezterm.nix
    ./home/xdg.nix
  ];

  home.username = "paleblue_2032";
  home.homeDirectory = "/home/paleblue_2032";

  home.stateVersion = "26.05";

  home.sessionVariables = {
    EDITOR = "emacs";
    BROWSER = "google-chrome-stable";
  };
}
