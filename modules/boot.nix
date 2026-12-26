{ inputs, pkgs, ... }:

{
  # CachyOS カーネル用の pinned オーバーレイ（バイナリキャッシュをヒットさせるため default ではなく pinned を使用）
  nixpkgs.overlays = [
    inputs.nix-cachyos-kernel.overlays.pinned
  ];

  # VirtualBox (vboxdrv) との互換性を優先して LTS + 非 LTO を選択。
  # CPU (Ryzen 5 5625U / Zen 3) が x86-64-v3 対応のため x86_64-v3 最適化版を使用。
  # pinned 側の linuxPackages-* は nixos-unstable 基準でホスト側 (nixos-26.11) の
  # virtualbox-host モジュールと引数・バージョンが噛み合わないため、
  # カーネル本体のみ pinned のキャッシュ済み derivation を使い、モジュール群はホスト側で組む
  boot.kernelPackages =
    (pkgs.linuxPackagesFor pkgs.cachyosKernels.linux-cachyos-lts-x86_64-v3).extend (
      final: prev: {
        # CachyOS カーネル固有の makeFlags を VirtualBox モジュールにも引き継ぐ
        virtualbox = prev.virtualbox.overrideAttrs (old: {
          makeFlags = (old.makeFlags or [ ]) ++ (final.kernel.commonMakeFlags or [ ]);
        });
      }
    );

  boot.loader.systemd-boot.enable = false;

  # ディスク直指定（\EFI\BOOT\BOOTX64.EFI）で起動する構成に合わせ、
  # NVRAM には触れずフォールバックパスを毎回自動更新させる
  # （efiInstallAsRemovable = true を有効にするには canTouchEfiVariables = false が必須）
  # boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.canTouchEfiVariables = false;

  boot.loader.grub = {
    enable = true;
    device = "nodev";
    efiSupport = true;
    efiInstallAsRemovable = true;

    splashImage = ./assets/boot-splash.png;

    useOSProber = true;
  };

  boot.loader.timeout = 10;

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192; # 8 GiB
    }
  ];

  services.bootvine.enable = true;

}
