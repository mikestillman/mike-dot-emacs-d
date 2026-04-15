;;; macaulay2-config.el --- Macaulay2 integration -*- lexical-binding: t; -*-

(add-to-list 'load-path "/opt/homebrew/share/emacs/site-lisp/macaulay2")
(add-to-list 'Info-default-directory-list "/opt/homebrew/share/info")

(unless (string-match-p "/opt/homebrew/bin" (or (getenv "PATH") ""))
  (setenv "PATH" (concat "/opt/homebrew/bin:" (getenv "PATH"))))

(load "M2-init" t)

(defun M2-set-send-to-buffer (buffer-name)
  (interactive "sM2 buffer name: ")
  (setq M2-send-to-buffer buffer-name))

(global-set-key [f3]  'M2-set-send-to-buffer)
(global-set-key [f11] 'M2-send-to-program)
(global-set-key [f12] 'M2)

(setq Info-hide-note-references 'hide)

(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '(M2-mode "M2-language-server")))

(provide 'macaulay2-config)
;;; macaulay2-config.el ends here
