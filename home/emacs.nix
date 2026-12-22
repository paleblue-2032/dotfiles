{ pkgs, ... }:

let
  earlyInit = ''
    ;;; early-init.el --- 起動前初期化設定 -*- lexical-binding: t; -*-

    ;;; Commentary:
    ;; フレーム生成前に読み込まれる設定。
    ;; UI 要素の事前無効化と GC・パッケージ初期化の最適化で起動時のチラつきと遅延を抑える。

    ;;; Code:

    ;; 起動中の GC を一時的に抑制し、init.el 読み込み完了後に適正値へ戻す
    (setq gc-cons-threshold most-positive-fixnum
          gc-cons-percentage 0.6)

    ;; パッケージ管理は Nix (home/emacs.nix) で宣言的に行う。
    ;; Nix が site-lisp/elpa に配置する autoloads を活かすため package-enable-at-startup は維持しつつ、
    ;; 外部アーカイブからの取得を無効化する。
    (setq package-archives nil)

    ;; フレーム生成前に不要な GUI 要素を無効化（起動時の一瞬のチラつきを防止）
    (push '(menu-bar-lines . 0) default-frame-alist)
    (push '(tool-bar-lines . 0) default-frame-alist)
    (push '(vertical-scroll-bars . nil) default-frame-alist)
    (push '(horizontal-scroll-bars . nil) default-frame-alist)

    ;; ピクセル単位のリサイズを許可（Niri などタイリング WM で端の隙間を防ぐ）
    (setq frame-resize-pixelwise t)

    ;; 起動時の暗色背景を先当てして白フラッシュを軽減（Dracula 背景色に合わせる）
    (push '(background-color . "#282a36") default-frame-alist)
    (push '(foreground-color . "#f8f8f2") default-frame-alist)

    ;; フォント設定（PlemolJP Console NF: 英語・日本語 1:2 幅比 + Nerd Fonts 同梱）
    (push '(font . "PlemolJP Console NF-12") default-frame-alist)

    ;; ネイティブコンパイルの冗長な警告ポップアップを抑制
    (setq native-comp-async-report-warnings-errors 'silent)

    ;; スタートアップ画面を無効化（dashboard を表示する）
    (setq inhibit-startup-screen t
          inhibit-startup-message t
          inhibit-startup-echo-area-message user-login-name
          frame-inhibit-implied-resize t)

    (provide 'early-init)
    ;;; early-init.el ends here
  '';

  initEl = ''
    ;;; init.el --- モダン Emacs 30 設定 -*- lexical-binding: t; -*-

    ;;; Commentary:
    ;; Liberty-pad (NixOS + Niri / Wayland + emacs-pgtk 30) 向けの宣言的 Emacs 設定。
    ;; - パッケージおよび Tree-sitter grammar はすべて home/emacs.nix で管理する。
    ;; - Emacs 標準キーバインドをベースに、Vertico / Corfu / Eglot / Tree-sitter でモダン化。

    ;;; Code:

    ;; ============================================================================
    ;; 1. パフォーマンス・基本挙動・クリーンアップ
    ;; ============================================================================

    ;; 起動完了後に GC 閾値を普段使い向けの値へ戻す（LSP 等の JSON 処理も意識して 32MB）
    (add-hook 'emacs-startup-hook
              (lambda ()
                (setq gc-cons-threshold (* 32 1024 1024)
                      gc-cons-percentage 0.1)))

    ;; サブプロセス（LSP サーバなど）からの読み込みバッファを拡大（既定 4KB → 1MB）
    (setq read-process-output-max (* 1024 1024))

    ;; Nix で配置する init.el は読み取り専用のため、Customize の出力先を別ファイルへ逃がす
    (let ((state-dir (expand-file-name "emacs/" (or (getenv "XDG_STATE_HOME") "~/.local/state"))))
      (make-directory state-dir t)
      (setq custom-file (expand-file-name "custom.el" state-dir))
      ;; キャッシュ・履歴ファイルを ~/.local/state/emacs/ 配下に集約する
      (setq no-littering-etc-directory (expand-file-name "etc/" state-dir)
            no-littering-var-directory (expand-file-name "var/" state-dir)))

    (require 'use-package)
    (setq use-package-always-ensure nil)

    ;; 履歴・自動保存ファイル類を散らかさない
    (use-package no-littering
      :demand t
      :config
      (no-littering-theme-backups))

    (when (file-exists-p custom-file)
      (load custom-file 'noerror 'nomessage))

    ;; 日本語・UTF-8 環境
    (set-language-environment "Japanese")
    (prefer-coding-system 'utf-8)
    (set-default-coding-systems 'utf-8)
    (set-terminal-coding-system 'utf-8)
    (set-keyboard-coding-system 'utf-8)

    ;; 既存 ~/.emacs の方針を引き継ぎ、バックアップ・ロックファイルを作らない
    (setq make-backup-files nil
          create-lockfiles nil
          auto-save-default t
          auto-save-timeout 20
          auto-save-interval 200)

    ;; 細かい使い勝手の改善
    (setq ring-bell-function 'ignore           ; ビープ音を無効化
          use-short-answers t                  ; yes/no を y/n に短縮
          confirm-kill-emacs 'y-or-n-p         ; 誤爆終了を防ぐ
          select-enable-clipboard t            ; Wayland/OS クリップボードと同期
          save-interprogram-paste-before-kill t
          kill-do-not-save-duplicates t
          require-final-newline t              ; ファイル末尾に改行を付与
          scroll-conservatively 101            ; 1行ずつ滑らかにスクロール
          scroll-margin 3
          next-screen-context-lines 5
          tab-always-indent 'complete          ; TAB でインデント後に補完も起動
          delete-by-moving-to-trash t)

    ;; インデント既定はスペース 2（言語モード側で適宜上書きされる）
    (setq-default indent-tabs-mode nil
                  tab-width 2
                  fill-column 100)

    ;; 選択範囲に文字を打ったら置換する（モダンエディタ標準の挙動）
    (delete-selection-mode 1)

    ;; 外部でファイルが変更されたら自動リロード（git checkout やフォーマッタ対応）
    (global-auto-revert-mode 1)
    (setq global-auto-revert-non-file-buffers t)

    ;; 括弧の対応ハイライトと自動閉じ括弧
    (show-paren-mode 1)
    (setq show-paren-delay 0.05
          show-paren-style 'parenthesis)
    (electric-pair-mode 1)

    ;; 履歴・カーソル位置・最近開いたファイルの永続化
    (savehist-mode 1)
    (save-place-mode 1)
    (recentf-mode 1)
    (setq recentf-max-saved-items 200
          history-length 500)

    ;; コンテキストメニュー（右クリック）とリピート操作の快適化
    (context-menu-mode 1)
    (repeat-mode 1)

    ;; 行番号・列番号・現在行ハイライト
    (column-number-mode 1)
    (global-hl-line-mode 1)
    (setq display-line-numbers-type t
          display-line-numbers-width-start t)
    (add-hook 'prog-mode-hook #'display-line-numbers-mode)
    (add-hook 'text-mode-hook #'display-line-numbers-mode)
    (add-hook 'conf-mode-hook #'display-line-numbers-mode)

    ;; Emacs 30 標準内蔵の which-key（プレフィックスキー後の候補一覧を自動表示）
    (use-package which-key
      :init
      (which-key-mode 1)
      :custom
      (which-key-idle-delay 0.4)
      (which-key-side-window-location 'bottom)
      (which-key-max-description-length 36)
      (which-key-add-column-padding 2))

    ;; ============================================================================
    ;; 2. テーマ・フォント・モダン UI（WezTerm / Noctalia と統一の Dracula）
    ;; ============================================================================

    ;; 絵文字・アイコン用フォントフォールバック（GUI フレーム生成時にも反映）
    (defun my/setup-fonts (&optional frame)
      "GUI フレーム向けにフォントとアイコン・絵文字フォールバックを設定する。"
      (when (display-graphic-p frame)
        (with-selected-frame (or frame (selected-frame))
          (when (member "PlemolJP Console NF" (font-family-list))
            (set-face-attribute 'default nil :family "PlemolJP Console NF" :height 120)
            (set-face-attribute 'fixed-pitch nil :family "PlemolJP Console NF" :height 1.0))
          (when (member "Noto Color Emoji" (font-family-list))
            (set-fontset-font t 'emoji (font-spec :family "Noto Color Emoji") nil 'prepend)))))

    (my/setup-fonts)
    (add-hook 'after-make-frame-functions #'my/setup-fonts)

    ;; テーマ: doom-dracula
    (use-package doom-themes
      :demand t
      :custom
      (doom-themes-enable-bold t)
      (doom-themes-enable-italic t)
      :config
      (load-theme 'doom-dracula t)
      (require 'doom-themes-ext-org nil t)
      (when (fboundp 'doom-themes-org-config)
        (doom-themes-org-config)))

    ;; アイコン基盤（nerd-fonts.symbols-only を利用）
    (use-package nerd-icons
      :custom
      (nerd-icons-font-family "Symbols Nerd Font Mono"))

    ;; モダンなモードライン
    (use-package doom-modeline
      :demand t
      :custom
      (doom-modeline-height 28)
      (doom-modeline-bar-width 4)
      (doom-modeline-icon t)
      (doom-modeline-major-mode-icon t)
      (doom-modeline-buffer-file-name-style 'truncate-upto-project)
      (doom-modeline-buffer-encoding t)
      (doom-modeline-indent-info nil)
      (doom-modeline-vcs-max-length 24)
      :config
      (doom-modeline-mode 1))

    ;; ウィンドウやモードラインにゆとりのある余白を付与
    (use-package spacious-padding
      :if (display-graphic-p)
      :demand t
      :custom
      (spacious-padding-widths
       '(:internal-border-width 10
         :header-line-width 4
         :mode-line-width 4
         :tab-width 4
         :right-divider-width 12
         :scroll-bar-width 8
         :fringe-width 8))
      :config
      (spacious-padding-mode 1))

    ;; スタートアップ・ダッシュボード
    (use-package dashboard
      :demand t
      :custom
      (dashboard-startup-banner 'official)
      (dashboard-banner-logo-title "Welcome to Emacs (Liberty-pad)")
      (dashboard-center-content t)
      (dashboard-vertically-center-content t)
      (dashboard-display-icons-p t)
      (dashboard-icon-type 'nerd-icons)
      (dashboard-set-heading-icons t)
      (dashboard-set-file-icons t)
      (dashboard-projects-backend 'project-el)
      (dashboard-items '((recents  . 8)
                         (projects . 5)
                         (bookmarks . 5)))
      :config
      (dashboard-setup-startup-hook))

    ;; Wayland / PGTK での滑らかなスクロール
    (use-package ultra-scroll
      :if (display-graphic-p)
      :demand t
      :custom
      (scroll-conservatively 101)
      (scroll-margin 0)
      :config
      (ultra-scroll-mode 1))

    ;; 括弧の色分け・TODO 強調・カラーコードプレビュー・インデントガイド
    (use-package rainbow-delimiters
      :hook (prog-mode . rainbow-delimiters-mode))

    (use-package hl-todo
      :hook ((prog-mode text-mode) . hl-todo-mode)
      :custom
      (hl-todo-keyword-faces
       '(("TODO"  . "#ffb86c")
         ("FIXME" . "#ff5555")
         ("NOTE"  . "#8be9fd")
         ("HACK"  . "#bd93f9")
         ("WARN"  . "#f1fa8c"))))

    (use-package colorful-mode
      :hook ((css-mode css-ts-mode html-mode web-mode nix-ts-mode emacs-lisp-mode) . colorful-mode))

    (use-package indent-bars
      :hook (prog-mode . indent-bars-mode)
      :custom
      (indent-bars-treesit-support t)
      (indent-bars-no-descend-lists t)
      (indent-bars-width-frac 0.15)
      (indent-bars-pad-frac 0.1)
      (indent-bars-color '(highlight :face-bg t :blend 0.25))
      (indent-bars-color-by-depth '(:palette ("#bd93f9" "#8be9fd" "#50fa7b" "#ffb86c") :blend 0.35))
      (indent-bars-highlight-current-depth '(:blend 0.7))
      ;; 端末 (emacs -nw) 実行時は自動で文字描画へフォールバック
      (indent-bars-prefer-character (not (display-graphic-p))))

    ;; Dired / Ibuffer にもアイコンを表示
    (use-package nerd-icons-dired
      :hook (dired-mode . nerd-icons-dired-mode))

    (use-package nerd-icons-ibuffer
      :hook (ibuffer-mode . nerd-icons-ibuffer-mode))

    ;; Dired の使い勝手向上
    (use-package dired
      :custom
      (dired-listing-switches "-alh --group-directories-first")
      (dired-dwim-target t)
      (dired-kill-when-opening-new-dired-buffer t))

    ;; ============================================================================
    ;; 3. ミニバッファ補完・検索スタック（Vertico + Orderless + Marginalia + Consult + Embark）
    ;; ============================================================================

    (use-package vertico
      :demand t
      :custom
      (vertico-count 14)
      (vertico-cycle t)
      (vertico-resize nil)
      :config
      (vertico-mode 1))

    (use-package orderless
      :demand t
      :custom
      (completion-styles '(orderless basic))
      (completion-category-defaults nil)
      (completion-category-overrides '((file (styles basic partial-completion)))))

    (use-package marginalia
      :demand t
      :config
      (marginalia-mode 1))

    (use-package nerd-icons-completion
      :after marginalia
      :demand t
      :config
      (nerd-icons-completion-mode 1)
      (add-hook 'marginalia-mode-hook #'nerd-icons-completion-marginalia-setup))

    (use-package consult
      :bind (;; 標準コマンドをモダンな検索・切替コマンドへ差し替え
             ("C-s"     . consult-line)
             ("C-x b"   . consult-buffer)
             ("C-x 4 b" . consult-buffer-other-window)
             ("C-x r b" . consult-bookmark)
             ("M-y"     . consult-yank-pop)
             ("M-g g"   . consult-goto-line)
             ("M-g M-g" . consult-goto-line)
             ("M-g i"   . consult-imenu)
             ("M-g I"   . consult-imenu-multi)
             ("M-g e"   . consult-compile-error)
             ("M-g f"   . consult-flymake)
             ;; プロジェクト横断検索（ripgrep / fd）
             ("M-s r"   . consult-ripgrep)
             ("M-s d"   . consult-fd)
             ("M-s l"   . consult-line)
             ("M-s L"   . consult-line-multi)
             ("M-s k"   . consult-keep-lines)
             ("M-s u"   . consult-focus-lines)
             ;; よく使うジャンプ系を C-c s 配下にも集約
             ("C-c s r" . consult-ripgrep)
             ("C-c s f" . consult-fd)
             ("C-c s l" . consult-line)
             ("C-c s b" . consult-buffer)
             ("C-c s i" . consult-imenu)
             ("C-c s o" . consult-outline))
      :custom
      (consult-narrow-key "<")
      (xref-show-xrefs-function #'consult-xref)
      (xref-show-definitions-function #'consult-xref))

    (use-package consult-eglot
      :after (consult eglot)
      :bind (:map eglot-mode-map
                  ("C-c l s" . consult-eglot-symbols)))

    ;; 候補に対するコンテキストアクション（C-. でアクション選択、E で wgrep エクスポート）
    (use-package embark
      :bind (("C-."   . embark-act)
             ("C-;"   . embark-dwim)
             ("C-h B" . embark-bindings))
      :custom
      (prefix-help-command #'embark-prefix-help-command))

    (use-package embark-consult
      :after (embark consult)
      :hook (embark-collect-mode . consult-preview-at-point-mode))

    ;; grep / ripgrep 結果バッファをそのまま編集して複数ファイルを一括書き換え
    (use-package wgrep
      :custom
      (wgrep-auto-save-buffer t))

    ;; ============================================================================
    ;; 4. インライン補完スタック（Corfu + Cape）
    ;; ============================================================================

    (use-package corfu
      :demand t
      :custom
      (corfu-auto t)
      (corfu-auto-delay 0.15)
      (corfu-auto-prefix 2)
      (corfu-cycle t)
      (corfu-preselect 'prompt)
      (corfu-quit-no-match 'separator)
      (corfu-popupinfo-delay '(0.4 . 0.2))
      :bind (:map corfu-map
                  ("TAB"       . corfu-next)
                  ([tab]       . corfu-next)
                  ("S-TAB"     . corfu-previous)
                  ([backtab]   . corfu-previous)
                  ("M-d"       . corfu-popupinfo-toggle))
      :config
      (global-corfu-mode 1)
      (corfu-popupinfo-mode 1)
      (corfu-history-mode 1))

    (use-package nerd-icons-corfu
      :after corfu
      :demand t
      :config
      (add-to-list 'corfu-margin-formatters #'nerd-icons-corfu-formatter))

    (use-package cape
      :demand t
      :config
      (add-hook 'completion-at-point-functions #'cape-dabbrev)
      (add-hook 'completion-at-point-functions #'cape-file)
      (add-hook 'completion-at-point-functions #'cape-elisp-block))

    ;; ============================================================================
    ;; 5. 編集・ナビゲーション支援（Emacs 標準操作を活かした快適化）
    ;; ============================================================================

    ;; Undo ツリーを視覚的にたどる
    (use-package vundo
      :bind ("C-x u" . vundo)
      :custom
      (vundo-glyph-alist vundo-unicode-symbols))

    ;; 複数ウィンドウを 1 キーで切替
    (use-package ace-window
      :bind ("M-o" . ace-window)
      :custom
      (aw-keys '(?a ?s ?d ?f ?g ?h ?j ?k ?l))
      (aw-scope 'frame))

    ;; 画面内の任意の位置へ 2 打鍵ジャンプ
    (use-package avy
      :bind (("M-j"   . avy-goto-char-timer)
             ("C-c j" . avy-goto-line)))

    ;; 構文単位で選択範囲を段階的に拡大（C-SPC が fcitx5 に奪われる場合の代替にも便利）
    (use-package expand-region
      :bind ("C-=" . er/expand-region))

    ;; C-a / C-e をスマート化（インデント先頭↔行頭、コード末尾↔行末をトグル）
    (use-package mwim
      :bind (("C-a" . mwim-beginning-of-code-or-line)
             ("C-e" . mwim-end-of-code-or-line)))

    ;; よりわかりやすいヘルプバッファ
    (use-package helpful
      :bind (("C-h f" . helpful-callable)
             ("C-h v" . helpful-variable)
             ("C-h k" . helpful-key)
             ("C-h x" . helpful-command)
             ("C-c C-d" . helpful-at-point)))

    ;; バッファ一覧を ibuffer に差し替え
    (global-set-key (kbd "C-x C-b") #'ibuffer)

    ;; ============================================================================
    ;; 6. Tree-sitter・言語モード・LSP (Eglot)・プロジェクト・direnv
    ;; ============================================================================

    ;; プロジェクトごとの .envrc (nix-direnv) をバッファ単位で自動反映
    ;; ※ Eglot より先に有効化しておくと、devShell 内の LSP / コンパイラを自動検出できる
    (use-package envrc
      :hook (after-init . envrc-global-mode))

    ;; Tree-sitter: 文法 (.so) はすべて Nix で同梱済みのため自動インストールは無効
    (use-package treesit
      :custom
      (treesit-font-lock-level 4))

    (use-package treesit-auto
      :demand t
      :custom
      (treesit-auto-install nil)
      :config
      (setq treesit-auto-langs
            '(bash c cpp c-sharp css go gomod html javascript json
                   nix python rust toml tsx typescript yaml))
      (treesit-auto-add-to-auto-mode-alist 'all)
      (global-treesit-auto-mode 1))

    ;; 個別言語モード
    (use-package nix-ts-mode
      :mode "\\.nix\\'")

    (use-package markdown-mode
      :mode (("\\.md\\'" . gfm-mode)
             ("\\.markdown\\'" . gfm-mode))
      :custom
      (markdown-fontify-code-blocks-natively t)
      (markdown-command "cat"))

    (use-package typst-ts-mode
      :mode "\\.typ\\'"
      :custom
      (typst-ts-mode-enable-raw-blocks-highlight t))

    (use-package yaml-mode
      :mode "\\.ya?ml\\'")

    (use-package rust-mode
      :custom
      (rust-mode-treesitter-derive t))

    (use-package go-mode
      :hook ((go-mode go-ts-mode) . (lambda ()
                                      (setq-local indent-tabs-mode t
                                                  tab-width 4))))

    ;; Emacs 内蔵 LSP クライアント (Eglot)
    (use-package eglot
      :hook (((nix-ts-mode
               rust-ts-mode rust-mode
               go-ts-mode go-mode
               python-ts-mode python-mode
               c-ts-mode c++-ts-mode c-mode c++-mode
               typst-ts-mode
               gfm-mode markdown-mode) . eglot-ensure))
      :bind (:map eglot-mode-map
                  ("C-c l a" . eglot-code-actions)
                  ("C-c l r" . eglot-rename)
                  ("C-c l f" . eglot-format-buffer)
                  ("C-c l d" . eldoc-doc-buffer)
                  ("C-c l R" . eglot-reconnect))
      :custom
      (eglot-autoshutdown t)
      (eglot-sync-connect 0)
      (eglot-events-buffer-config '(:size 0 :format full))
      (eglot-extend-to-xref t)
      :config
      ;; Nix: nixd を使用（nixfmt による整形も含む）
      (add-to-list 'eglot-server-programs
                   '((nix-ts-mode nix-mode) . ("nixd")))
      ;; Python: basedpyright を優先
      (add-to-list 'eglot-server-programs
                   '((python-ts-mode python-mode) . ("basedpyright-langserver" "--stdio")))
      ;; Typst: tinymist
      (add-to-list 'eglot-server-programs
                   '(typst-ts-mode . ("tinymist")))
      ;; Markdown: marksman
      (add-to-list 'eglot-server-programs
                   '((gfm-mode markdown-mode) . ("marksman" "server")))

      ;; ワークスペース設定（nixd のフォーマッタ指定など）
      (setq-default eglot-workspace-configuration
                    '(:nixd (:formatting (:command ["nixfmt"]))
                      :tinymist (:exportPdf "onSave"))))

    ;; ヘッダーラインに現在の関数・セクションのパンくずリストを表示
    (use-package breadcrumb
      :hook (prog-mode . breadcrumb-local-mode))

    ;; 非同期コードフォーマッタ（C-c f で手動整形。自動保存整形したい場合は apheleia-mode を有効化）
    (use-package apheleia
      :bind ("C-c f" . apheleia-format-buffer)
      :config
      (setf (alist-get 'nixfmt apheleia-formatters) '("nixfmt"))
      (setf (alist-get 'nix-ts-mode apheleia-mode-alist) 'nixfmt)
      (setf (alist-get 'python-ts-mode apheleia-mode-alist) '(ruff ruff-isort))
      (setf (alist-get 'python-mode apheleia-mode-alist) '(ruff ruff-isort)))

    ;; プロジェクト管理（内蔵 project.el）
    (use-package project
      :bind-keymap ("C-c p" . project-prefix-map))

    ;; ============================================================================
    ;; 7. Git・ターミナル・Org
    ;; ============================================================================

    ;; 最強の Git クライアント Magit
    (use-package magit
      :bind (("C-x g"   . magit-status)
             ("C-c g s" . magit-status)
             ("C-c g b" . magit-blame-addition)
             ("C-c g l" . magit-log-buffer-file))
      :custom
      (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))

    ;; 左ガターに Git 差分をリアルタイム表示
    (use-package diff-hl
      :demand t
      :hook ((magit-pre-refresh  . diff-hl-magit-pre-refresh)
             (magit-post-refresh . diff-hl-magit-post-refresh)
             (dired-mode         . diff-hl-dired-mode))
      :config
      (global-diff-hl-mode 1)
      (unless (display-graphic-p)
        (diff-hl-margin-mode 1)))

    ;; 高速ネイティブターミナル（libvterm 利用）
    (use-package vterm
      :bind ("C-c t" . vterm)
      :custom
      (vterm-max-scrollback 10000)
      (vterm-kill-buffer-on-exit t))

    ;; Org mode をモダンに装飾
    (use-package org
      :custom
      (org-startup-indented t)
      (org-hide-emphasis-markers t)
      (org-pretty-entities t)
      (org-ellipsis " ▾")
      (org-src-fontify-natively t)
      (org-src-tab-acts-natively t))

    (use-package org-modern
      :hook ((org-mode . org-modern-mode)
             (org-agenda-finalize . org-modern-agenda)))

    (provide 'init)
    ;;; init.el ends here
  '';
in

{
  # Emacs 本体は Wayland ネイティブ (PGTK) + ネイティブコンパイル版を使用。
  # modules/packages.nix の通常 emacs と衝突しないよう、こちらに一本化する。
  programs.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;

    extraPackages = epkgs:
      with epkgs;
      [
        # --- 基盤・クリーンアップ ---
        no-littering

        # --- テーマ・UI・アイコン ---
        doom-themes
        doom-modeline
        nerd-icons
        nerd-icons-completion
        nerd-icons-corfu
        nerd-icons-dired
        nerd-icons-ibuffer
        dashboard
        spacious-padding
        ultra-scroll
        rainbow-delimiters
        hl-todo
        colorful-mode
        indent-bars
        breadcrumb
        org-modern

        # --- ミニバッファ補完・検索スタック ---
        vertico
        orderless
        marginalia
        consult
        consult-eglot
        embark
        embark-consult
        wgrep

        # --- インライン補完スタック ---
        corfu
        cape

        # --- 編集・ナビゲーション支援 ---
        vundo
        ace-window
        avy
        expand-region
        mwim
        helpful

        # --- 開発・Git・ターミナル・環境連携 ---
        magit
        diff-hl
        vterm
        envrc
        apheleia

        # --- 言語モード・Tree-sitter ---
        treesit-auto
        nix-ts-mode
        markdown-mode
        typst-ts-mode
        yaml-mode
        rust-mode
        go-mode

        # Tree-sitter 文法 (.so) は collision を避けるため with-grammars でまとめて導入
        (treesit-grammars.with-grammars (p: [
          p.tree-sitter-bash
          p.tree-sitter-c
          p.tree-sitter-cpp
          p.tree-sitter-c-sharp
          p.tree-sitter-css
          p.tree-sitter-go
          p.tree-sitter-gomod
          p.tree-sitter-html
          p.tree-sitter-javascript
          p.tree-sitter-json
          p.tree-sitter-markdown
          p.tree-sitter-markdown-inline
          p.tree-sitter-nix
          p.tree-sitter-python
          p.tree-sitter-rust
          p.tree-sitter-toml
          p.tree-sitter-tsx
          p.tree-sitter-typescript
          p.tree-sitter-typst
          p.tree-sitter-yaml
        ]))
      ];
  };

  # Emacs の検索・LSP・フォーマットで使う CLI ツール群
  home.packages = with pkgs; [
    # consult-ripgrep / consult-fd 用の高速検索ツール
    ripgrep
    fd

    # LSP サーバ・フォーマッタ（Eglot / Apheleia から自動利用）
    nixd
    nixfmt
    rust-analyzer
    gopls
    basedpyright
    ruff
    clang-tools
    tinymist
    marksman
  ];

  # XDG 準拠の設定ファイル (~/.config/emacs/) として宣言的に配置。
  # 注意: ~/.emacs や ~/.emacs.d が存在すると Emacs はそちらを優先してこれらを読まない。
  xdg.configFile = {
    "emacs/early-init.el".text = earlyInit;
    "emacs/init.el".text = initEl;
  };
}
