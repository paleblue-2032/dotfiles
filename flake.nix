{
  description = "Liberty-pad NixOS Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    
    momoi-say = {
      url = "github:haruki-nikaidou/momoisay-rs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.inputs.nixpkgs.follows = "nixpkgs";
    };

    clpcat = {
      url = "github:paleblue-2032/clappingcat_on_terminal";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    commandcode-gui-app = {
      url = "github:paleblue-2032/commandcode-gui-app";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dpgk = {
      url = "github:shibadogcap/dpgk/v0.1.3";
      flake = false;
    };

    leaf = {
      url = "github:RivoLink/leaf/1.29.3";
      flake = false;
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-hazkey = {
      url = "github:aster-void/nix-hazkey";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yohaku = {
      url = "github:paleblue-2032/yohaku";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bootvine = {
      url = "git+https://codeberg.org/wvhulle/bootvine";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Google Antigravity（非公式パッケージ）。現状は CLI の `agy` のみ使用
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Gemini に Desktop Commander を MCP 接続する OAuth 認証プロキシ。
    # flake ではない（Python 単一ファイル）のでソースだけ取り込む。
    # 承認フォーム再送時の invalid_csrf を修正したローカル版を使う
    # （上流へ還元するまでの間。上流が直したら URL に戻す）
    gemini-desktop-commander-mcp = {
      url = "path:/home/paleblue_2032/Projects/gemini-desktop-commander-mcp";
      flake = false;
    };
    
  };

  outputs = inputs@{ self, nixpkgs, nixos-hardware, home-manager, niri, noctalia-greeter,  ... }:
  let
    system = "x86_64-linux";
    hostname = "Liberty-pad";
  in
  {
    nixosConfigurations.${hostname} =
      nixpkgs.lib.nixosSystem {
        inherit system;

        specialArgs = {
          inherit inputs;
        };

        modules = [

          ./hardware-configuration.nix
          ./configuration.nix

          inputs.bootvine.nixosModules.default

          nixos-hardware.nixosModules.common-cpu-amd
          nixos-hardware.nixosModules.common-gpu-amd
          nixos-hardware.nixosModules.lenovo-thinkpad-e14-amd

          niri.nixosModules.niri

          inputs.noctalia-greeter.nixosModules.default

          home-manager.nixosModules.home-manager

          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;

            # アプリが実行時に作るファイル（mimeapps.list 等）と衝突したとき、
            # 既存ファイルを .backup に退避して有効化を継続する
            home-manager.backupFileExtension = "backup";

            home-manager.extraSpecialArgs = {
              inherit inputs;
            };

            home-manager.users.paleblue_2032 = import ./home.nix;
          }

        ];
      };
  };
}
