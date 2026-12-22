{ pkgs, ... }:

let
  ini = pkgs.formats.ini { };
  iniGlobal = pkgs.formats.iniWithGlobalSection { };

  # fcitx5 の入力メソッド構成。jp 配列 + mio を既定にする（旧 hazkey は復帰用にコメントアウト）。
  profile = ini.generate "fcitx5-profile" {
    GroupOrder."0" = "Default";

    "Groups/0" = {
      Name = "Default";
      "Default Layout" = "jp";
      # DefaultIM = "hazkey";
      DefaultIM = "mio";
    };

    "Groups/0/Items/0".Name = "keyboard-jp";
    # "Groups/0/Items/1".Name = "hazkey";
    "Groups/0/Items/1".Name = "mio";
  };

  # 入力切替キー。Zenkaku_Hankaku を残す。
  config = ini.generate "fcitx5-config" {
    "Hotkey/TriggerKeys" = {
      "0" = "Control+space";
      "1" = "Zenkaku_Hankaku";
      "2" = "Hangul";
    };

    "Hotkey/AltTriggerKeys"."0" = "Shift_L";
    "Hotkey/EnumerateGroupForwardKeys"."0" = "Super+space";
    "Hotkey/EnumerateGroupBackwardKeys"."0" = "Shift+Super+space";
  };

  # Hazkey アドオンの設定。LastVersion は nix-hazkey のバージョンに合わせる。
  hazkey = iniGlobal.generate "fcitx5-hazkey" {
    globalSection = {
      LastVersion = "0.2.1";
      showTabToSelect = "True";
    };
  };

  # Classic UI のテーマ設定。Mio 同梱の「水脈」ダークテーマを適用する。
  classicui = iniGlobal.generate "fcitx5-classicui" {
    globalSection = {
      "Vertical Candidate List" = "True";
      Theme = "mio";
      DarkTheme = "mio";
      UseDarkTheme = "True";
      UseAccentColor = "False";
      Font = "Noto Sans CJK JP 11";
    };
  };

  # hazkey-server のプロファイル。JSON は hazkey-server 自身が
  # alwaysPrintEnumsAsInts で書き出す形式に合わせ、enum は整数で指定する。
  # 読み込み側は JSON に無いキーを既定値で補完しないため、全フィールドを明示する。
  # 値を変えたら `nixos-rebuild switch` 後、hazkey-server を再起動する。
  hazkeyProfile = {
    profileName = "Default";
    # 1 = AUTO_CONVERT_DISABLED, 3 = AUTO_CONVERT_FOR_MULTIPLE_CHARS
    autoConvertMode = 3;
    # 3 = AUX_TEXT_SHOW_WHEN_CURSOR_NOT_AT_END
    auxTextMode = 3;
    # 2 = SUGGESTION_LIST_SHOW_NORMAL_RESULTS, 3 = SUGGESTION_LIST_SHOW_PREDICTIVE_RESULTS
    # 3 は予測候補も出す。入力速度より候補の豊富さを取るなら 3、
    # 打鍵あたりのコストを少しでも削るなら 2。
    suggestionListMode = 3;
    useRichSuggestion = true;
    numSuggestions = 3;
    numCandidatesPerPage = 9;
    useRichCandidates = false;
    useInputHistory = true;
    stopStoreNewHistory = false;
    specialConversionMode = {
      commaSeparatedNumber = true;
      mailDomain = true;
      calendar = true;
      time = true;
      romanTypography = true;
      unicodeCodepoint = true;
      hazkeyVersion = true;
      halfwidthKatakana = true;
      extendedEmoji = true;
    };
    enabledKeymaps = [
      {
        name = "Fullwidth Number";
        isBuiltIn = true;
        filename = "Fullwidth Number";
      }
      {
        name = "Fullwidth Symbol";
        isBuiltIn = true;
        filename = "Fullwidth Symbol";
      }
      {
        name = "Japanese Symbol";
        isBuiltIn = true;
        filename = "Japanese Symbol";
      }
      {
        name = "Fullwidth Space";
        isBuiltIn = true;
        filename = "Fullwidth Space";
      }
    ];
    enabledTables = [
      {
        name = "Romaji";
        isBuiltIn = true;
        filename = "Romaji";
      }
    ];
    submodeEntryPointChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    zenzaiBackendDeviceName = "CPU";
    zenzaiEnable = false;
    # 1 打鍵あたりの推論回数。小さいほど速いが変換品質が落ちる。
    zenzaiInferLimit = 10;
    # 左文脈 40 文字をプロンプトに前置する。OFF にすると打鍵ごとのコストは下がるが
    # 文脈依存の変換が効かなくなるため有効のまま。
    zenzaiContextualMode = true;
    zenzaiProfile = "";
  };
in

{
  # fcitx5 のユーザー設定を宣言的に配置する。
  # fcitx5-configtool での実行時変更は rebuild で戻るため、変更はこのファイルを編集する。
  xdg.configFile = {
    "fcitx5/profile".source = profile;
    "fcitx5/config".source = config;
    "fcitx5/conf/classicui.conf".source = classicui;
    "fcitx5/conf/hazkey.conf".source = hazkey;
    "hazkey/config.json".source = (pkgs.formats.json {}).generate "hazkey-config.json" [ hazkeyProfile ];
  };
}
