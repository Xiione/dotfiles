(in-package #:autolith)

;; Shorten stock statusline labels without changing their styles.
(defvar *local-original-status-details* (fdefinition 'terminal-status-details))
(defvar *local-original-context-meter* (fdefinition 'terminal-ui/context-meter-spans))

(defun local-status-details (state)
  (loop for span in (funcall *local-original-status-details* state)
        collect (if (and (eq (terminal-span-style span) :status-dim)
                         (string= (terminal-span-text span) " · git "))
                    (termdown:item-with-text span " · " :role :status-dim)
                    span)))

(defun local-context-meter (ui width)
  (when (plusp width)
    (let ((label " used"))
      ;; Give the stock renderer room for the suffix before stripping it.
      (termdown:fit-spans
       (loop for span in (funcall *local-original-context-meter* ui (+ width (length label)))
             for text = (terminal-span-text span)
             for end = (- (length text) (length label))
             collect (if (and (eq (terminal-span-style span) :context-gray)
                              (>= end 0)
                              (string= text label :start1 end))
                         (termdown:item-with-text span (subseq text 0 end) :role :context-gray)
                         span))
       width))))

(setf (fdefinition 'terminal-status-details) #'local-status-details
      (fdefinition 'terminal-ui/context-meter-spans) #'local-context-meter)

;; Match git.staged in Neovim's lua/user/cfg/icons.lua (Codicons Check).
(defparameter *local-tool-success-glyph* #\)

(defun local-tool-success-label (text)
  "Replace the stock check at the start of a tool status label, if present."
  (when (and (stringp text) (uiop:string-prefix-p "✓ " text))
    (concatenate 'string (string *local-tool-success-glyph*) (subseq text 1))))

;;; Keep the original functions across config reloads. Delegate all layout,
;;; styling, and click handling to Autolith's renderers.
(defvar *local-original-tool-record-entry*
  (fdefinition 'terminal-ui-fullscreen/record-entry))
(defvar *local-original-tool-entry-layout*
  (fdefinition 'application/tool-entry-from-description))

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

(setf (fdefinition 'terminal-ui-fullscreen/record-entry) #'local-tool-record-entry
      (fdefinition 'application/tool-entry-from-description) #'local-tool-entry-layout)

(defun local-enable-mouse (terminal state)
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

;; Some Neovim-hosted Zellij panes do not answer mode queries. Bare Kitty's
;; DA reply can end in a semicolon that Clinedi rejects. In either case, use
;; SGR mouse reporting after the fallback and let Clinedi reset it on exit.
(dolist (name '(clinedi::terminal--enter-basic-screen clinedi::terminal--confirm-screen))
  (sb-int:unencapsulate name :local-zellij-mouse)
  (sb-int:unencapsulate name :local-mouse)
  (when (or (and (uiop:getenv "NVIM") (uiop:getenv "ZELLIJ_PANE_ID"))
            (and (equal (uiop:getenv "TERM") "xterm-kitty")
                 (uiop:getenvp "KITTY_WINDOW_ID")
                 (not (uiop:getenvp "NVIM"))
                 (not (uiop:getenvp "ZELLIJ_PANE_ID"))))
    (sb-int:encapsulate name :local-mouse
                        (lambda (next terminal state &rest arguments)
                          (multiple-value-prog1 (apply next terminal state arguments)
                            (local-enable-mouse terminal state))))))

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
      (let* ((text (terminal/spans-text spans))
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
                           for candidate = (terminal-ui/image-label number)
                          unless (or (assoc candidate attachments :test #'string=)
                                     (search candidate text))
                            return candidate)))
        (line-editor-handle-event editor (list :insert label))
        (setf (terminal-ui-image-attachments ui)
              (nconc attachments (list (cons label pathname))))
        t))))

(dolist (hook '((terminal-ui/render-prompt-content . local-style-composer)
                (terminal/render-spans . local-style-images)
                (terminal-ui/apply-editor-event . local-delete-image)
                (terminal-ui/attach-pasted-image . local-attach-image)))
  (sb-int:unencapsulate (car hook) :local-composer-images)
  (sb-int:encapsulate (car hook) :local-composer-images (cdr hook)))

;;; Reuse Autolith's link hit-testing and send file links to the Neovim host.
;;; Sidekick's Zellij pane can outlive the Neovim that first started it.
(defun local-file-link (url)
  (handler-case
      (let* ((uri (quri:uri url))
             (host (quri:uri-host uri))
             (path (quri:uri-path uri)))
        (when (and (equalp (quri:uri-scheme uri) "file")
                   (or (null host) (string= host "") (string-equal host "localhost"))
                   (not (quri:uri-query uri))
                   (stringp path) (uiop:string-prefix-p "/" path))
          (values (resource-uri-decode url path)
                  (when (quri:uri-fragment uri)
                    (resource-uri-decode url (quri:uri-fragment uri))))))
    (error () nil)))

(defun local-citation-server (&optional (session (uiop:getenv "ZELLIJ_SESSION_NAME"))
                                         (state (or (uiop:getenvp "XDG_STATE_HOME")
                                                    (merge-pathnames ".local/state/" (user-homedir-pathname)))))
  (if (and session (cl-ppcre:scan "\\Aautolith [0-9a-f]+\\z" session))
      (let ((file (merge-pathnames (format nil "nvim/sidekick/rendezvous/~A.json" session)
                                   (uiop:ensure-directory-pathname state))))
        (values (ignore-errors
                  (let* ((record (yason:parse (uiop:read-file-string file)))
                         (server (gethash "server" record)))
                    (when (and (eql (gethash "version" record) 1)
                               (equal (gethash "session" record) session)
                               (stringp server) (uiop:string-prefix-p "/" server))
                      server)))
                t))
      (let ((server (uiop:getenvp "NVIM"))) (values server (not (null server))))))

(defun local-vim-string (text)
  "Quote TEXT as Vim expression data, never as an Ex command."
  (when (some (lambda (character) (or (< (char-code character) 32)
                                     (= (char-code character) 127)))
              text)
    (error "Control character in citation"))
  (with-output-to-string (out)
    (write-char #\' out)
    (loop for character across text do
      (when (char= character #\') (write-char character out))
      (write-char character out))
    (write-char #\' out)))

(defun local-send-file-link (server path fragment)
  (let ((expression (format nil "luaeval(\"require('user.lib.citations').open_file_link(_A[1], _A[2])\", [~A, ~A])"
                            (local-vim-string path) (local-vim-string (or fragment "")))))
    (multiple-value-bind (output diagnostics status)
        (uiop:run-program (list "nvim" "--server" server "--remote-expr" expression)
                          :output :string :error-output :string :ignore-error-status t)
      (declare (ignore diagnostics))
      ;; The remote expression returns 1 when the editor callback is scheduled.
      ;; File-open and picker errors are reported by Neovim itself.
      (and (zerop status)
           (string= (string-trim '(#\Space #\Tab #\Return #\Newline) output) "1")))))

(defun local-open-file-link (next ui url)
  (multiple-value-bind (path fragment) (local-file-link url)
    (multiple-value-bind (server hosted-p) (when path (local-citation-server))
      (if hosted-p
          (or (and server (ignore-errors (local-send-file-link server path fragment)))
              (progn
                (terminal-ui/transcript-action-notice ui "could not send citation to Neovim")
                nil))
          (funcall next ui url)))))

(sb-int:unencapsulate 'terminal-ui-open-url :local-file-links)
(sb-int:encapsulate 'terminal-ui-open-url :local-file-links #'local-open-file-link)

;; Carry the physical key alongside its configured action until focus is known.
;; Enter can arrive as LF, so recognize Ctrl-J only when CSI-u identifies it.
;; A legacy terminal may also send byte 8 for Ctrl-Backspace.
(defvar *local-list-input-p* nil)
(defvar *local-list-arrow* nil)

(defun local-read-screen-event (next screen)
  (let ((*local-list-input-p* t))
    (funcall next screen)))

(defun local-read-list-key (next &rest arguments &key (stream *standard-input*) &allow-other-keys)
  (if *local-list-input-p*
      (let* ((character (peek-char nil stream nil nil))
             (*local-list-arrow* (case (and character (char-code character))
                                     (8 :left) (11 :up) (12 :right)))
             (event (apply next arguments)))
        (if *local-list-arrow*
            (list :local-list-key *local-list-arrow* event)
            event))
      (apply next arguments)))

(defun local-note-list-key (next code modifiers &optional shifted)
  (when (and *local-list-input-p* (= modifiers 4))
    (let ((arrow (case code (104 :left) (106 :down) (107 :up) (108 :right))))
      (when arrow (setf *local-list-arrow* arrow))))
  (funcall next code modifiers shifted))

(defun local-list-key-p (event)
  (and (consp event) (eq (first event) :local-list-key)))

(defun local-resolve-list-key (next bindings event)
  (if (local-list-key-p event)
      (list :local-list-key (second event) (funcall next bindings (third event)))
      (funcall next bindings event)))

(defun local-list-event (event &optional (navigating-p t))
  (if (local-list-key-p event)
      (if navigating-p (second event) (third event))
      event))

(defun local-completion-visible-p (ui)
  (with-terminal-ui-locked (ui)
    (or (terminal-ui-completion-menu-present-p ui)
        (terminal-ui-completion-active-p ui)
        (and (terminal-ui/completion-offered-p ui)
             (nth-value 2 (terminal-completion-matches (terminal-ui-terminal ui) ui))))))

(defmethod terminal-ui-dispatch-event :around ((ui terminal-ui) port event)
  (if (local-list-key-p event)
      (terminal-ui-dispatch-event ui port (local-list-event event (local-completion-visible-p ui)))
      (call-next-method)))

(defmethod screen-panel-event :around ((panel world-sidebar) event)
  (call-next-method panel (local-list-event event)))

(defun local-picker-event (next entry event &rest arguments)
  (apply next entry (local-list-event event (channel-view-interaction-picker entry)) arguments))

(defun local-fact-event (next manager event)
  (funcall next manager (local-list-event event)))

(dolist (hook '((world-terminal-screen-read-event . local-read-screen-event)
                (clinedi:read-event . local-read-list-key)
                (terminal-keybinds-action . local-resolve-list-key)
                (clinedi::input--character-key-event . local-note-list-key)
                (channel-view-interaction/event . local-picker-event)
                (fact-manager/event . local-fact-event)))
  (sb-int:unencapsulate (car hook) :local-list-navigation)
  (sb-int:encapsulate (car hook) :local-list-navigation (cdr hook)))

;; Clinedi decodes Ctrl-Tab and Ctrl-Space to the same event. Keep Ctrl-Tab
;; distinct so it can still return to the current channel without opening a row.
(defun local-decode-ctrl-tab (next code modifiers &optional shifted)
  (if (and (= code 9) (= modifiers 4))
      :ctrl-tab
      (funcall next code modifiers shifted)))

(sb-int:unencapsulate 'clinedi::input--character-key-event :local-ctrl-tab)
(sb-int:encapsulate 'clinedi::input--character-key-event :local-ctrl-tab #'local-decode-ctrl-tab)
(setf (gethash "Ctrl-Tab" *terminal-key-events*) :ctrl-tab)

(defun local-route-sidebar-selection (next screen event)
  (funcall next screen
           (case event
             (:toggle-sidebar-focus :focus-next)
             (:focus-next
              (if (and (typep (world-terminal-screen-panel screen) 'world-sidebar)
                       (world-terminal-screen-panel-focused-p screen))
                  :submit
                  :focus-next))
             (otherwise event))))

(sb-int:unencapsulate 'world-terminal-screen-filter-event :local-sidebar-selection)
(sb-int:encapsulate 'world-terminal-screen-filter-event :local-sidebar-selection
                    #'local-route-sidebar-selection)

(setkey :focus-next '("Ctrl-Space" . "Focus the channels sidebar or open its selection.")
        :toggle-sidebar-focus '("Ctrl-Tab" . "Move focus between the sidebar and the channel."))

;; Clinedi folds Shift-Up/Down into plain arrows. Keep just these two
;; modifier combinations distinct so setkey can bind them independently.
(sb-int:unencapsulate 'clinedi::input--navigation-key-event :local-shift-arrows)
(sb-int:encapsulate 'clinedi::input--navigation-key-event :local-shift-arrows
                    (lambda (next key modifiers)
                      (cond ((and (= modifiers 1) (eq key :up)) :shift-up)
                            ((and (= modifiers 1) (eq key :down)) :shift-down)
                            (t (funcall next key modifiers)))))
(setf (gethash "Shift-Up" *terminal-key-events*) :shift-up
      (gethash "Shift-Down" *terminal-key-events*) :shift-down)

(defun local-next-effort (options current step)
  "Return the effort STEP levels away, stopping at either end."
  (when options
    (let ((index (position current options :test #'equal))
          (last-index (1- (length options))))
      (nth (if index
               (max 0 (min last-index (+ index step)))
               (if (plusp step) 0 last-index))
           options))))

(defun local-set-effort (view effort)
  (channel-subscription-call view :invoke :operation "effort" :arguments (list effort)))

(defun local-step-effort (view step)
  (handler-case
      (let* ((settings (getf (channel-subscription-call view :settings) :items))
             (record (find "reasoning-effort" settings
                           :key (lambda (item) (getf item :name)) :test #'equal))
             (current (getf record :value))
             (effort (local-next-effort (getf record :options) current step)))
        (when (and effort (not (equal effort current)))
          (local-set-effort view effort)))
    ((or autolith-error world-protocol-error) (condition)
      (channel-view/failure view condition)))
  nil)

(defmethod terminal-ui-dispatch-event ((ui terminal-ui) (view channel-view) (event (eql :effort-up)))
  (unless (terminal-ui-boot-divert-event ui event)
    (local-step-effort view 1)))

(defmethod terminal-ui-dispatch-event ((ui terminal-ui) (view channel-view) (event (eql :effort-down)))
  (unless (terminal-ui-boot-divert-event ui event)
    (local-step-effort view -1)))

(defvar *local-welcome-configuration* nil)
(defvar *local-welcome-effort* nil)

(defun local-welcome-view (next screen configuration banner &rest arguments)
  (let ((*local-welcome-configuration* configuration)
        (*local-welcome-effort* nil))
    (let ((request (apply next screen configuration banner arguments)))
      ;; A blank Enter can open a channel without an initial message.
      (when (and *local-welcome-effort* (eq (first request) :switch)
                 (getf (rest request) :new-p) (not (getf (rest request) :session-id)))
        (setf (getf (rest request) :initial-input)
              (list* :local-effort *local-welcome-effort* (getf (rest request) :initial-input))))
      request)))

(defun local-step-welcome-effort (ui step)
  (let ((configuration *local-welcome-configuration*))
    (when (and configuration (configuration-model-selected-p configuration))
      (let* ((default (config :reasoning-effort configuration))
             (current (or *local-welcome-effort* default))
             (options (configuration/reasoning-efforts-for
                       (config :model configuration) (config :model-provider configuration)))
             (effort (local-next-effort options current step)))
        (when (and effort (not (equal effort current)))
          (setf *local-welcome-effort* (unless (equal effort default) effort))
          (let ((status (configuration-status-state configuration nil)))
            (setf (getf status :effort) effort)
            (terminal-ui-set-idle-status-details ui (terminal-status-details status))))))))

(defmethod terminal-ui-dispatch-event ((ui terminal-ui) (port welcome-input-port) (event (eql :effort-up)))
  (unless (terminal-ui-boot-divert-event ui event)
    (local-step-welcome-effort ui 1)))

(defmethod terminal-ui-dispatch-event ((ui terminal-ui) (port welcome-input-port) (event (eql :effort-down)))
  (unless (terminal-ui-boot-divert-event ui event)
    (local-step-welcome-effort ui -1)))

(defun local-submit-initial-input (next view input)
  ;; Apply to the new channel's own configuration before admitting its first turn.
  (when-let ((effort (getf input :local-effort)))
    (handler-case (local-set-effort view effort)
      ((or autolith-error world-protocol-error) (condition)
        (when (getf input :action)
          (terminal-ui-set-input (channel-view-ui view) (getf input :payload)))
        (channel-view/failure view condition)
        (return-from local-submit-initial-input nil)))
    (unless (getf input :action)
      (return-from local-submit-initial-input nil)))
  (funcall next view input))

(dolist (hook '((welcome-view-run . local-welcome-view)
                (channel-view/submit-initial-input . local-submit-initial-input)))
  (sb-int:unencapsulate (car hook) :local-welcome-effort)
  (sb-int:encapsulate (car hook) :local-welcome-effort (cdr hook)))

(setkey :effort-up '("Shift-Up" . "Raise reasoning effort.")
        :effort-down '("Shift-Down" . "Lower reasoning effort."))

(defmethod terminal-ui-dispatch-event ((ui terminal-ui) port (event (eql :clear-composer)))
  (unless (terminal-ui-boot-divert-event ui event)
    (terminal-ui-set-input ui "")
    (input-port-apply port :cleared))
  nil)

(setkey :clear-composer '("Ctrl-C" . "Clear the composer without submitting it."))
