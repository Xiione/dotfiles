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

(defun local-enable-zellij-mouse (terminal state)
  "Enable SGR mouse reporting when fullscreen started without mode replies."
  (when (and (eq (clinedi::terminal-state-screen-status state) :active)
             (null (clinedi::terminal-state-screen-reports state))
             (equal (mapcar #'car (clinedi::terminal-state-screen state))
                    '(:alternate-screen)))
    (dolist (mode '(1006 1002))
      (clinedi::terminal--change-state terminal mode
                                      (clinedi::terminal--dec-mode mode t)
                                      :inverse (clinedi::terminal--dec-mode mode nil)
                                      :screen-p t))))

;; Zellij handles mouse mode switches, but the mode queries Clinedi needs can
;; go unanswered. In a Neovim-hosted Zellij pane, enable reporting after the
;; fullscreen fallback and let Clinedi reset both modes on screen exit.
(when (and (uiop:getenv "NVIM") (uiop:getenv "ZELLIJ_PANE_ID"))
  (dolist (name '(clinedi::terminal--enter-basic-screen clinedi::terminal--confirm-screen))
    (sb-int:unencapsulate name :local-zellij-mouse)
    (sb-int:encapsulate name :local-zellij-mouse
                        (lambda (next terminal state &rest arguments)
                          (multiple-value-prog1 (apply next terminal state arguments)
                            (local-enable-zellij-mouse terminal state))))))

;;; Autolith stores images alongside editable labels. Style and delete only
;;; unambiguous labels backed by draft attachments.
(defparameter *local-composer-images* nil)

(defun local-image-ranges (text attachments)
  (sort (loop for (label . pathname) in attachments
              for start = (search label text)
              when (and pathname start
                        (= 1 (count label attachments :key #'car :test #'string=))
                        (not (search label text :start2 (1+ start))))
                collect (cons start (+ start (length label))))
        #'< :key #'car))

(defun local-style-composer (next ui columns)
  (let ((*local-composer-images* (terminal-ui-image-attachments ui)))
    (funcall next ui columns)))

(defun local-style-images (next terminal spans &rest arguments)
  (when (and *local-composer-images* (clinedi:terminal-styled-p terminal)
             (notany (lambda (span) (member (terminal-span-style span) '(:brand :lisp-prompt)))
                     spans))
    (let* ((text (terminal--spans-text spans))
           (ranges (local-image-ranges text *local-composer-images*)))
      (when ranges
        (setf spans
              (loop with offset = 0
                    for (start . end) in ranges
                    append (termdown::termdown--spans-subseq spans offset start) into styled
                    collect (terminal-span :selected (subseq text start end)) into styled
                    do (setf offset end)
                    finally (return (nconc styled (termdown::termdown--spans-subseq
                                                   spans offset (length text)))))))))
  (apply next terminal spans arguments))

(defun local-delete-image (next ui event)
  (let* ((editor (terminal-ui-editor ui))
         (attachments (terminal-ui-image-attachments ui))
         (command (and attachments (clinedi:line-editor-command-for-event editor event)))
         (cursor (line-editor-cursor editor))
         (index (case command
                  (:backspace (1- cursor))
                  ((:delete :end-of-input) cursor)))
         (text (line-editor-text editor))
         (range (and index
                     (find-if (lambda (range) (<= (car range) index (1- (cdr range))))
                              (local-image-ranges text attachments)))))
    (if range
        (progn
          (clinedi:line-editor-set-text
           editor (concatenate 'string (subseq text 0 (car range)) (subseq text (cdr range)))
           :cursor (car range))
          (values :changed nil))
        (funcall next ui event))))

(defun local-attach-image (next ui pasted-text)
  (declare (ignore next))
  (let ((pathname (image-input-recognize-pasted-path pasted-text)))
    (when pathname
      (let* ((editor (terminal-ui-editor ui))
             (text (line-editor-text editor))
             (attachments (terminal-ui-image-attachments ui))
             ;; Deleting an earlier image can leave a gap in the numbering.
             (label (loop for number from (1+ (length attachments))
                          for candidate = (terminal-ui--image-label number)
                          unless (or (assoc candidate attachments :test #'string=)
                                     (search candidate text))
                            return candidate)))
        (line-editor-handle-event editor (list :insert label))
        (setf (terminal-ui-image-attachments ui)
              (nconc attachments (list (cons label pathname))))
        t))))

(dolist (hook '((terminal-ui--render-prompt-content . local-style-composer)
                (terminal--render-spans . local-style-images)
                (terminal-ui--apply-editor-event . local-delete-image)
                (terminal-ui--attach-pasted-image . local-attach-image)))
  (sb-int:unencapsulate (car hook) :local-composer-images)
  (sb-int:encapsulate (car hook) :local-composer-images (cdr hook)))
