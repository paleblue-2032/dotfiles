{ pkgs, ... }:

{
  users.users.paleblue_2032 = {
    isNormalUser = true;
    description = "paleblue_2032";
    shell = pkgs.zsh;

    # ログアウト後も MCP プロキシ等のユーザーサービスを動かし続ける
    linger = true;

    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
    ];
  };
}
