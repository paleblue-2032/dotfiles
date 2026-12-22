{ pkgs, ... }:

{
  fonts = {
    fontDir.enable = true;

    packages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      biz-ud-gothic
      plemoljp-nf
      # Moralerspace は試用後に PlemolJP NF へ戻したため無効化
      # moralerspace-hw
      nerd-fonts.symbols-only
      noto-fonts-color-emoji
      corefonts
    ];
  };
}
