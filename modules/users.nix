{ pkgs, ... }:

{
  users.users.paleblue_2032 = {
    isNormalUser = true;
    description = "paleblue_2032";
    shell = pkgs.zsh;

    # ログアウト後もユーザーサービスを動かし続ける
    linger = true;

    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
    ];
  };
}
