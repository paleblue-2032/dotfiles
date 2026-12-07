{ ... }:

{
  # Floorp はプロファイルを ~/.config/floorp に作るため configPath を明示する。
  # 既定の configPath は .floorp で、指定しないと既存プロファイルが置き去りになる
  programs.floorp = {
    enable = true;
    configPath = ".config/floorp";

    profiles.default = {
      id = 0;

      # 既存プロファイルのディレクトリ名。これを変えると履歴やログインが引き継がれない
      path = "sh5s5mvr.default";

      settings = {
        # --- タブ操作 ---

        # 新しいタブを現在のタブの隣に開く（末尾ではなく）
        "browser.tabs.insertAfterCurrent" = true;

        # ブックマークを現在のタブではなく新しいタブで開く
        "browser.tabs.loadBookmarksInTabs" = true;

        # 最後の 1 枚を閉じてもウィンドウを閉じない（誤操作対策）
        "browser.tabs.closeWindowWithLastTab" = false;

        # URL バーの検索候補にスポンサー広告を出さない
        "browser.urlbar.suggest.quicksuggest.sponsored" = false;

        # --- 軽量化 ---

        # メモリ圧迫時に未使用タブを自動破棄する（既定 false）。
        # Linux では commit space 残 200MB 未満か空きメモリ 5% 未満でしか
        # 発動しないため、通常利用ではほぼ何も起きない保険的な設定
        "browser.tabs.unloadOnLowMemory" = true;

        # タブ切替を速くするための予備コンテンツプロセスを常駐させない（既定 true）。
        # 切替時の体感はわずかに落ちるが、常時 1 プロセス分のメモリを節約できる
        "browser.tabs.remote.warmup.enabled" = false;

        # 新規タブページ（about:newtab）を裏で先読みしない（既定 true）。
        # 新規タブを開いた瞬間の表示はわずかに遅くなるが、起動時のメモリが減る
        "browser.newtab.preload" = false;

        # セッション（開いているタブの状態）をディスクへ書き出す間隔。
        # 既定 15 秒 → 60 秒にして書き込み回数を 1/4 に減らす。
        # クラッシュ時に失うタブ復元情報が最大 1 分ぶんになる点だけ注意
        "browser.sessionstore.interval" = 60000;

        # ピン留めタブも起動時に一斉ロードせず、クリックしたとき読み込む（既定 false）。
        # ピン留めを多用しているほど起動が軽くなる
        "browser.sessionstore.restore_pinned_tabs_on_demand" = true;

        # ページサムネイル画像の生成を止める（既定は無効化フラグ未定義＝生成する）。
        # 新規タブや履歴画面のサムネが不要なら、CPU とディスクの無駄な消費を削れる
        "browser.pagethumbnails.capturing_disabled" = true;

        # アクセシビリティ API（支援技術向けの UI ツリー構築）を無効化（既定 0）。
        # スクリーンリーダーや一部の拡張機能を使うなら 0 に戻すこと
        "accessibility.force_disabled" = 1;

        # --- 使っていない機能の停止 ---

        # Floorp の IP Protection（VPN）は未ログインだと認証できず常駐するだけなので止める
        "browser.ipProtection.enabled" = false;
      };
    };
  };
}
