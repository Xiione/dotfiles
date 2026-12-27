(in-package #:autolith)

;; Match git.staged in Neovim's lua/user/cfg/icons.lua (Codicons Check).
(defparameter *local-tool-success-glyph* #\)

(defun local-tool-success-label (text)
  "Replace the stock check at the start of a tool status label, if present."
  (when (and (stringp text) (uiop:string-prefix-p "✓ " text))
    (concatenate 'string (string *local-tool-success-glyph*) (subseq text 1))))

;;; Keep the original functions across config reloads. Delegate all layout,
;;; styling, and click handling to Autolith's renderers.
(defvar *local-original-tool-record-entry*
  (fdefinition 'terminal-ui-fullscreen--record-entry))
(defvar *local-original-tool-entry-layout*
  (fdefinition 'application--tool-entry-from-description))

(defun local-tool-record-entry (entry state body)
  (let ((rendered (funcall *local-original-tool-record-entry* entry state body)))
    (if (eq state :success)
        (loop with header-p = t
              for span in rendered
              for text = (terminal-span-text span)
              for label = (and header-p
                               (eq (terminal-span-style span) :success)
                               (local-tool-success-label text))
              collect (if label (termdown:item-with-text span label :role :success) span)
              when (find #\Newline text) do (setf header-p nil))
        rendered)))

(defun local-tool-entry-layout (description columns)
  (let ((label (and (eq (getf description :style) :success)
                    (local-tool-success-label (getf description :header)))))
    (when label
      (setf description (copy-list description)
            (getf description :header) label))
    (funcall *local-original-tool-entry-layout* description columns)))

(setf (fdefinition 'terminal-ui-fullscreen--record-entry) #'local-tool-record-entry
      (fdefinition 'application--tool-entry-from-description) #'local-tool-entry-layout)
