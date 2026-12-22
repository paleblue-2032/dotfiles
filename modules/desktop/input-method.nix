{ pkgs, inputs, ... }:

let
  # hazkey は mio へ移行したため無効化（復帰用に保持）
  # Zenzai の推論は打鍵ごとに走るため、モデルサイズがそのまま入力の重さになる。
  # v3.2-small (73MB) より v3.1-xsmall (20MB) の方が 1 打鍵あたり約半分の CPU で済む。
  # zenzaiModel = inputs.nix-hazkey.packages.${pkgs.stdenv.hostPlatform.system}."zenzai_v3_1-xsmall";
in

{
  imports = [
    # inputs.nix-hazkey.nixosModules.hazkey
    inputs.mio.nixosModules.default
  ];

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5.addons = with pkgs; [
      # mozc は hazkey → mio に移行したため無効化
      # fcitx5-mozc
      fcitx5-gtk
      qt6Packages.fcitx5-configtool
    ];

    fcitx5.waylandFrontend = true;
  };

  # 自作日本語入力 mio（fcitx5 アドオン + 常駐変換デーモン miod + 292万語 MIODICT2）
  services.mio = {
    enable = true;
    inputMethod = "fcitx5";
    daemon = true;
    panel = false;
    # nixpkgs 26.11 の cargo-setup-hook が LIBSQLITE3_SYS_USE_PKG_CONFIG=1 を立てるため、
    # システム sqlite と C/C++ シム (ibus/fcitx5) 向けの -lsqlite3 を補う
    package = inputs.mio.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.sqlite ];
      NIX_LDFLAGS = "${old.NIX_LDFLAGS or ""} -lsqlite3";
    });
  };

  # hazkey は mio に移行したため無効化
  # services.hazkey = {
  #   enable = true;
  #   zenzai.package = zenzaiModel;
  # };
  #
  # systemd.user.services.hazkey-server.serviceConfig = {
  #   Nice = 10;
  #   CPUQuota = "600%";
  # };
}
