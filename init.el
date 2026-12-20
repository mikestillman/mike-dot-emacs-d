;;; init.el --- Mike's Emacs configuration -*- lexical-binding: t; -*-

;;;; Package management --------------------------------------------------

(require 'package)
(setq package-archives
      '(("gnu"   . "https://elpa.gnu.org/packages/")
        ("melpa" . "https://melpa.org/packages/")))
(package-initialize)

(unless package-archive-contents
  (package-refresh-contents))

(unless (package-installed-p 'use-package)
  (package-install 'use-package))
(require 'use-package)
(setq use-package-always-ensure t)

;;;; Load path ---------------------------------------------------------

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;;;; Core settings -----------------------------------------------------

(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(compilation-ask-about-save nil)
 '(compilation-read-command nil)
 '(compilation-scroll-output t)
 '(compile-command "make ")
 '(delete-auto-save-files 1)
 '(make-backup-files nil)
 '(package-selected-packages
   '(M2-d-mode agent-shell clang-format eri exec-path-from-shell go-mode
               haskell-mode just-mode magit markdown-mode rust-mode
               tree-sitter-langs typescript-mode vterm))
 '(safe-local-variable-values '((tags-file-name . "TAGS")))
 '(tool-bar-mode nil)
 '(truncate-lines t)
 '(visible-bell t))

(when (fboundp 'tool-bar-mode) (tool-bar-mode 0))
(unless (display-graphic-p) (menu-bar-mode -1))

(when (display-graphic-p)
  (load-theme 'wheatgrass t))

(setq display-buffer-overriding-action '((display-buffer-use-some-window)))

(add-hook 'emacs-startup-hook (lambda () (delete-other-windows)) t)

;;;; Indentation -------------------------------------------------------

(setq-default indent-tabs-mode nil)
(setq-default tab-width 4)
(setq indent-line-function 'insert-tab)

;;;; Server ------------------------------------------------------------

(require 'server)
(unless (server-running-p) (server-start))

(setenv "EDITOR" "emacsclient")

;;;; Terminal (emacs -nw inside tmux) ----------------------------------

;; Kills (M-w, C-k, ...) also go to the clipboard of the terminal you are
;; typing at, via tmux and OSC 52 -- e.g. the Mac's clipboard when this
;; emacs runs in tmux on another machine over ssh.  Needs `set-clipboard on'
;; in tmux.conf, and in iTerm2 "Applications in terminal may access
;; clipboard".  Must be set in init.el: the terminal is set up right after.
(setq xterm-tmux-extra-capabilities '(modifyOtherKeys setSelection))

;; Make `git help` readable in a shell buffer by stripping every char
;; (crude — strips everything matching ".", which happens to dodge the
;; pager prompt; keep as-is unless you want proper ANSI stripping).
;;(setenv "PAGER" "sed s/.//g")
(setenv "GIT_PAGER" "cat")

;;;; Custom functions --------------------------------------------------

(defun update-screen ()
  (set-window-start (selected-window) (window-start (selected-window))))

(defun visible-horizontally ()
  (save-excursion
    (and
     (<= 0 (- (current-column) (window-hscroll (selected-window))))
     (< (- (current-column) (window-hscroll (selected-window)))
        (window-width (selected-window))))))

(defun toggle-truncate-lines ()
  "Toggle truncate-lines; adjust horizontal scroll so point stays visible."
  (interactive)
  (setq truncate-lines (not truncate-lines))
  (if truncate-lines
      (unless (visible-horizontally)
        (set-window-hscroll
         (selected-window)
         (- (current-column) (/ (window-width) 2))))
    (set-window-hscroll (selected-window) 0))
  (update-screen))

(defun tf-toggle-tab-width-setting ()
  "Toggle tab-width between 4 and 8."
  (interactive)
  (setq tab-width (if (= tab-width 8) 4 8))
  (redraw-display))

(defun kill-this-buffer ()
  "Kill the current buffer without prompting."
  (interactive)
  (kill-buffer (current-buffer)))

(defun save-all-buffers ()
  "Save all visited files without asking."
  (interactive)
  (save-some-buffers t))

;;;; Keybindings -------------------------------------------------------

(global-unset-key [(meta k)])           ; was kill-sentence

(global-set-key [(control x) (b)]          'switch-to-buffer)
(global-set-key [(control x) (control k)]  'kill-this-buffer)
(global-set-key [(control x) (control y)]  'save-all-buffers)
(global-set-key [(control x) (control e)]  'compile)
(global-set-key [(control x) (k)]          'kill-compilation)

(global-set-key [(meta s)]         'tags-search)
(global-set-key [(meta R)]         'tags-query-replace)
(global-set-key [(meta control r)] 'query-replace-regexp)
(global-set-key [(meta r)]         'replace-regexp)
(global-set-key [(meta ?,)]        'tags-loop-continue)
(global-set-key [(meta space)]     'just-one-space)

(global-set-key [(control c) (control p)] 'list-processes)
(global-set-key [(control c) (control e)] 'eval-current-buffer)
(global-set-key [(control c) (=)]         'goto-line)
(global-set-key [(control c) (t)]         'toggle-source)

(global-set-key [f6]        'toggle-truncate-lines)
(global-set-key (kbd "<f8>") 'tf-toggle-tab-width-setting)
(global-set-key [f9]        'comint-previous-matching-input-from-input)

;;;; Compilation -------------------------------------------------------

(put 'compile-command 'safe-local-variable 'stringp)
(make-variable-buffer-local 'compile-command)

;;;; Utilities ---------------------------------------------------------

(require 'toggle-source)

;;;; Packages ----------------------------------------------------------

(use-package magit)

(use-package exec-path-from-shell
  :if (or (display-graphic-p) (daemonp))
  :config
  (exec-path-from-shell-initialize))

(use-package agent-shell
  :commands (agent-shell
             agent-shell-anthropic-start-claude-code
             agent-shell-openai-start-codex))

(use-package markdown-mode)

(use-package haskell-mode
  :hook (haskell-mode . haskell-indentation-mode))

(use-package go-mode
  :bind (:map go-mode-map
         ("M-." . godef-jump)))

(use-package clang-format
  :bind ([C-M-tab] . clang-format-region)
  :config
  (setq clang-format-executable "/opt/homebrew/opt/llvm/bin/clang-format"))

;;;; C / C++ ----------------------------------------------------------

;; Prefer tree-sitter variants for highlighting/indentation.
(add-to-list 'major-mode-remap-alist '(c-mode   . c-ts-mode))
(add-to-list 'major-mode-remap-alist '(c++-mode . c++-ts-mode))

;; Grammar sources for `M-x treesit-install-language-grammar`.
(setq treesit-language-source-alist
      '((c   . ("https://github.com/tree-sitter/tree-sitter-c"))
        (cpp . ("https://github.com/tree-sitter/tree-sitter-cpp"))))

;; Auto-install missing grammars on first startup.
(dolist (lang '(c cpp))
  (unless (treesit-language-available-p lang)
    (treesit-install-language-grammar lang)))

;; Auto-start clangd (LSP) in C/C++ buffers.
(add-hook 'c-mode-hook      'eglot-ensure)
(add-hook 'c++-mode-hook    'eglot-ensure)
(add-hook 'c-ts-mode-hook   'eglot-ensure)
(add-hook 'c++-ts-mode-hook 'eglot-ensure)

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '((c-mode c-ts-mode c++-mode c++-ts-mode)
                 . ("clangd"
                    "--background-index"
                    "--clang-tidy"
                    "--header-insertion=never"
                    "-j=8"))))

(use-package tree-sitter)
(use-package tree-sitter-langs)

;;;;; Rust --------------------------------------------------------
(use-package rust-mode
  :ensure t
  :hook (rust-mode . eglot-ensure)
  :custom
  (rust-format-on-save t))


;;;; Macaulay 2 --------------------------------------------------------

;; Macaulay 2 start
(load "~/.emacs-Macaulay2" t)
;; Macaulay 2 end

(message "Loaded init file: got to part 1. %s" user-init-file)

(require 'macaulay2-config)

;; (add-to-list 'eglot-server-programs '(M2-mode "M2-language-server"))

;;;; Lean4 from d-torrance

(message "Loaded init file: got to part 2. %s" user-init-file)

(add-to-list 'load-path "~/src/git-from-others/dtorrance/lean4-mode")

(message "Loaded init file: got to part 3. %s" user-init-file)

(require 'lean4-mode)

(message "Loaded init file: %s" user-init-file)

;;; init.el ends here
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(default ((t (:inherit nil :extend nil :stipple nil :background "#02109b" :foreground "wheat" :inverse-video nil :box nil :strike-through nil :overline nil :underline nil :slant normal :weight regular :height 120 :width normal :foundry "nil" :family "Menlo")))))

