{ pkgs, inputs, ... }:

let
  # Zenzai の推論は打鍵ごとに走るため、モデルサイズがそのまま入力の重さになる。
  # v3.2-small (73MB) より v3.1-xsmall (20MB) の方が 1 打鍵あたり約半分の CPU で済む。
  zenzaiModel = inputs.nix-hazkey.packages.${pkgs.stdenv.hostPlatform.system}."zenzai_v3_1-xsmall";
in

{
  imports = [
    inputs.nix-hazkey.nixosModules.hazkey
  ];

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5.addons = with pkgs; [
      # mozc は hazkey に移行したため無効化
      # fcitx5-mozc
      fcitx5-gtk
      qt6Packages.fcitx5-configtool
    ];

    fcitx5.waylandFrontend = true;
  };

  services.hazkey = {
    enable = true;
    zenzai.package = zenzaiModel;
  };

  # Zenzai の推論スレッドは常に 8 本立ち上がり、入力中は CPU を大きく使う。
  # 他の作業（ビルド等）と競合したときに IME 側が固まらないよう、CPU 優先度を下げる。
  systemd.user.services.hazkey-server.serviceConfig = {
    Nice = 10;
    # アイドル時は 0% なので、上限は「入力が滞らない」程度に余裕を持たせる。
    CPUQuota = "600%";
  };
}
