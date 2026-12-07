{ pkgs, ... }:

{
  # VirtualBox で Windows の動作確認を行うための設定。
  # カーネルモジュール (vboxdrv) を有効化し、ユーザーを vboxusers に入れる。
  virtualisation.virtualbox.host.enable = true;
  virtualisation.virtualbox.host.enableExtensionPack = false;

  users.extraGroups.vboxusers.members = [ "paleblue_2032" ];

  # Guest 側（Windows）で使う拡張のホスト側パッケージ。
  environment.systemPackages = with pkgs; [
    virtualbox
  ];

  # USB デバイスを VM に渡せるようにする（必要になったら使う）。
  virtualisation.virtualbox.host.enableKvm = false;
}
