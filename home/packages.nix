{ pkgs, inputs, ... }:

let
  pkgs-unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = pkgs.config;
  };

  dpgk = pkgs.buildGoModule {
    pname = "dpgk";
    version = "0.1.3";

    src = inputs.dpgk;

    vendorHash = "sha256-XFA6L37L4iMS+3+iNkHGhP56SJ29WQW3D7fFWm3hUAg=";

    subPackages = [ "." ];

    ldflags = [
      "-s"
      "-w"
    ];
  };

  leaf = pkgs.rustPlatform.buildRustPackage {
    pname = "leaf-markdown-viewer";
    version = "1.29.3";

    src = inputs.leaf;

    cargoLock.lockFile = "${inputs.leaf}/Cargo.lock";

    # 26.11 の buildRustPackage は RUSTONIG_SYSTEM_LIBONIG を設定するため pkg-config + oniguruma を渡す
    nativeBuildInputs = [
      pkgs.cmake
      pkgs.pkg-config
    ];
    buildInputs = [ pkgs.oniguruma ];

    doCheck = false;

    meta.mainProgram = "leaf";
  };
in

{
  home.packages = with pkgs; [
    discord
    google-chrome
    teams-for-linux
    obs-studio
    conky
    tree
    unzip
    zip
    wl-clipboard
    slurp
    brightnessctl
    dpgk
    vrcx
    thunderbird
    agent-browser
    papers
    pkgs-unstable.lmstudio
    # Hugging Face CLI（v1 系のためコマンド名は hf）
    python3Packages.huggingface-hub
    leaf

    inputs.llm-agents.packages.${pkgs.system}.command-code
    inputs.commandcode-gui-app.packages.${pkgs.system}.default
    inputs.momoi-say.packages.${pkgs.system}.momoisay
    inputs.clpcat.packages.${pkgs.system}.clpcat
    inputs.yohaku.packages.${pkgs.system}.yohaku
    # コマンド名は agy（Gemini CLI の後継）
    inputs.antigravity-nix.packages.${pkgs.system}.google-antigravity-cli
  ];
}
