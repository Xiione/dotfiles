(in-package #:autolith)

;; Keep the startup preference here; Autolith rewrites preferences.sexp.
(unless (config :turn-timestamps-p *user-init-configuration*)
  (setf (config :turn-timestamps-p *user-init-configuration*) t))
