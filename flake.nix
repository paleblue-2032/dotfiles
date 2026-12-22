{
  description = "Liberty-pad NixOS Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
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

    # リポジトリが private の間はローカル git から取得（public 化後は github:paleblue-2032/mio へ変更可）
    mio = {
      url = "git+file:///home/paleblue_2032/Projects/mio";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yohaku = {
      url = "github:paleblue-2032/yohaku";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixOS 26.11 で nixpkgs 本体に services.bootvine が取り込まれたため標準モジュールを使用
    # bootvine = {
    #   url = "git+https://codeberg.org/wvhulle/bootvine";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # Google Antigravity（非公式パッケージ）。現状は CLI の `agy` のみ使用
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # CachyOS カーネル。バイナリキャッシュを効かせるため release ブランチを使い、
    # nixpkgs.follows は指定しない（指定するとハッシュが変わってローカルビルドになる）
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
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

          # NixOS 26.11 標準の services.bootvine モジュールを使用
          # inputs.bootvine.nixosModules.default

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
