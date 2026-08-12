(in-package #:tome.server)

(defvar *notebook* nil)
(defvar *cell-clipboard* nil)
(defvar *notebooks* (make-hash-table :test #'equal))
(defvar *current-notebook-id* nil)
(defvar *next-notebook-id* 1)
(defvar *auth-token* nil)

(defparameter *session-file*
  (merge-pathnames "sessions/session.lisp" (uiop:getcwd)))

(defparameter *uploads-directory*
  (merge-pathnames "uploads/" (uiop:getcwd)))

(defun next-notebook-id ()
  (prog1 (format nil "notebook-~D" *next-notebook-id*)
    (incf *next-notebook-id*)))

(defun set-current-notebook (notebook &optional id)
  (let ((id (or id (next-notebook-id))))
    (setf (gethash id *notebooks*) notebook
          *current-notebook-id* id
          *notebook* notebook)
    id))

(defun ensure-notebook-store ()
  (when (zerop (hash-table-count *notebooks*))
    (set-current-notebook (or *notebook* (make-notebook :language :en))))
  (unless (and *current-notebook-id*
               (gethash *current-notebook-id* *notebooks*))
    (maphash (lambda (id notebook)
               (declare (ignore notebook))
               (setf *current-notebook-id* id))
             *notebooks*))
  (setf *notebook* (gethash *current-notebook-id* *notebooks*)))

(defun current-notebook ()
  (ensure-notebook-store)
  *notebook*)

(defun open-notebook-entries ()
  (ensure-notebook-store)
  (let ((entries nil))
    (maphash (lambda (id notebook)
               (push (list :id id
                           :title (notebook-title notebook)
                           :path (and (notebook-path notebook)
                                      (namestring (notebook-path notebook))))
                     entries))
             *notebooks*)
    (sort entries #'string<
          :key (lambda (entry) (getf entry :id)))))

(defun auth-required-p ()
  (and *auth-token*
       (not (tome.util:blank-string-p *auth-token*))))

(defun localhost-host-p (host)
  (member host '("127.0.0.1" "localhost") :test #'string=))

(defun cookie-token (request)
  (let ((cookie (header-value (request-headers request) "cookie")))
    (when cookie
      (loop for part in (tome.util:split-string cookie #\;)
            for trimmed = (tome.util:trim part)
            when (tome.util:string-prefix-p "tome-token=" trimmed)
              return (subseq trimmed (length "tome-token="))))))

(defun request-token (request)
  (or (param request "token")
      (query-param request "token")
      (header-value (request-headers request) "x-tome-token")
      (cookie-token request)))

(defun authorized-request-p (request)
  (or (not (auth-required-p))
      (string= (or (request-token request) "") *auth-token*)))

(defun auth-cookie-header ()
  (format nil "tome-token=~A; Path=/; SameSite=Strict; HttpOnly" *auth-token*))

(defun login-response (&optional message)
  (html-response
   (format nil "<!doctype html><html><head><meta charset=\"utf-8\"><title>Tome login</title></head><body><main style=\"max-width:420px;margin:48px auto;font-family:sans-serif\"><h1>Tome</h1>~@[<p>~A</p>~]<form method=\"post\" action=\"/login\"><label>Token<input name=\"token\" type=\"password\" autofocus></label><button type=\"submit\">Login</button></form></main></body></html>"
           (and message (tome.http:html-escape message)))))

(defun handle-login (request)
  (if (and (auth-required-p)
           (string= (or (param request "token") "") *auth-token*))
      (typed-response "See Other"
                      "text/plain; charset=utf-8"
                      303
                      `(("Location" . "/")
                        ("Set-Cookie" . ,(auth-cookie-header))))
      (login-response "Invalid token.")))

(defun redirect-home (&optional message)
  (redirect-response
   (if message
       (format nil "/?message=~A" (tome.http:url-encode message))
       "/")))

(defun notebook-current-path (notebook)
  (or (notebook-path notebook) *default-notebook-file*))

(defun checkpoint-path (path)
  (parse-namestring (format nil "~A.checkpoint" (namestring path))))

(defun run-code-cells (notebook cells)
  (dolist (cell cells)
    (when (eq (cell-type cell) :code)
      (evaluate-cell cell :execution-count (next-execution-count notebook)))))

(defun cells-before (notebook target-cell)
  (loop for cell in (tome.notebook:notebook-cells notebook)
        until (eq cell target-cell)
        collect cell))

(defun cells-from (notebook target-cell)
  (loop with collect-p = nil
        for cell in (tome.notebook:notebook-cells notebook)
        when (eq cell target-cell)
          do (setf collect-p t)
        when collect-p
          collect cell))

(defun handle-settings (request)
  (let ((notebook (current-notebook)))
    (setf (notebook-title notebook) (or (param request "title") (notebook-title notebook))
          (notebook-authors notebook) (or (param request "authors") (notebook-authors notebook))
          (notebook-abstract notebook) (or (param request "abstract") (notebook-abstract notebook))
          (notebook-keywords notebook) (or (param request "keywords") (notebook-keywords notebook))
          (notebook-language notebook) (normalize-language (or (param request "language")
                                                               (notebook-language notebook))))
    (redirect-home (text :paper-saved (notebook-language notebook)))))

(defun handle-cell-action (request)
  (let* ((notebook (current-notebook))
         (cell (find-cell notebook (param request "id")))
         (action (or (param request "action") "save")))
    (unless cell
      (return-from handle-cell-action (bad-request-response "Unknown cell.")))
    (unless (string= action "delete")
      (update-cell cell
                   :type (param request "type")
                   :content (param request "content")
                   :tags (param request "tags")))
    (cond
      ((string= action "run")
       (evaluate-cell cell :execution-count (next-execution-count notebook)))
      ((string= action "run-above")
       (run-code-cells notebook (cells-before notebook cell)))
      ((string= action "run-below")
       (run-code-cells notebook (cells-from notebook cell)))
      ((string= action "delete") (delete-cell notebook (param request "id")))
      ((string= action "duplicate") (duplicate-cell notebook (param request "id")))
      ((string= action "copy")
       (setf *cell-clipboard* (cell-copy-data cell)))
      ((string= action "cut")
       (setf *cell-clipboard* (cell-copy-data cell))
       (delete-cell notebook (param request "id")))
      ((string= action "paste-above")
       (paste-cell notebook *cell-clipboard* :before-id (param request "id")))
      ((string= action "paste-below")
       (paste-cell notebook *cell-clipboard* :after-id (param request "id")))
      ((string= action "insert-above")
       (add-cell notebook
                 :type (cell-type cell)
                 :content (default-content-for-cell-type (cell-type cell)
                                                         (notebook-language notebook))
                 :before-id (param request "id")))
      ((string= action "add-below")
       (add-cell notebook
                 :type (cell-type cell)
                 :content (default-content-for-cell-type (cell-type cell)
                                                         (notebook-language notebook))
                 :after-id (param request "id")))
      ((string= action "toggle-output")
       (setf (cell-output-hidden-p cell) (not (cell-output-hidden-p cell))))
      ((string= action "up") (move-cell notebook (param request "id") :up))
      ((string= action "down") (move-cell notebook (param request "id") :down)))
    (redirect-home)))

(defun default-content-for-cell-type (type language)
  (declare (ignore language))
  (case type
    (:code "(+ 1 2)")
    (:raw "Raw text exported without Markdown rendering.")
    (:section "New Section")
    (:bibliography "- Author. Title. Venue, year.")
    (:image "/files/example.svg")
    (:plot "0,0
1,1
2,4
3,9")
    (t "")))

(defun handle-add-cell (request)
  (let* ((notebook (current-notebook))
         (type (normalize-cell-type (or (param request "type") "code"))))
    (add-cell notebook
              :type type
              :content (default-content-for-cell-type type (notebook-language notebook))))
  (redirect-home))

(defun handle-paste-cell ()
  (let ((notebook (current-notebook)))
    (paste-cell notebook *cell-clipboard*)
    (redirect-home)))

(defun resolve-notebook-path (path)
  (ensure-page-extension
   (if (or (null path) (tome.util:blank-string-p path))
       *default-notebook-file*
       path)))

(defun handle-save-notebook (request)
  (let* ((notebook (current-notebook))
         (path (save-notebook notebook
                              (if (param request "path")
                                  (resolve-notebook-path (param request "path"))
                                  (notebook-current-path notebook)))))
    (declare (ignore path))
    (redirect-home (text :notebook-saved (notebook-language notebook)))))

(defun dialog-message (reason language)
  (ecase reason
    (:canceled (text :file-dialog-canceled language))
    (:unavailable (text :file-dialog-unavailable language))))

(defun handle-save-notebook-as ()
  (let* ((notebook (current-notebook))
         (language (notebook-language notebook)))
    (multiple-value-bind (path reason)
        (choose-page-path :save :default-path (notebook-current-path notebook))
      (if path
          (progn
            (save-notebook notebook path)
            (redirect-home (text :notebook-saved language)))
          (redirect-home (dialog-message reason language))))))

(defun handle-save-checkpoint ()
  (let* ((notebook (current-notebook))
         (path (notebook-current-path notebook))
         (checkpoint (checkpoint-path path)))
    (save-notebook notebook path)
    (tome.util:write-file-string checkpoint (tome.util:read-file-string path))
    (redirect-home (text :checkpoint-saved (notebook-language notebook)))))

(defun handle-restore-checkpoint ()
  (let* ((notebook (current-notebook))
         (path (notebook-current-path notebook))
         (checkpoint (checkpoint-path path)))
    (if (probe-file checkpoint)
        (progn
          (let ((restored (load-notebook checkpoint)))
            (setf (notebook-path restored) path)
            (set-current-notebook restored *current-notebook-id*)
            (redirect-home (text :checkpoint-restored (notebook-language restored)))))
        (redirect-home (text :checkpoint-missing (notebook-language notebook))))))

(defun handle-load-notebook (request)
  (handler-case
      (progn
        (set-current-notebook
         (load-notebook (resolve-notebook-path (param request "path")))
         *current-notebook-id*)
        (redirect-home (text :notebook-loaded (notebook-language *notebook*))))
    (error (condition)
      (bad-request-response (format nil "~A" condition)))))

(defun handle-open-notebook-dialog ()
  (let* ((notebook (current-notebook))
         (language (notebook-language notebook)))
    (multiple-value-bind (path reason)
        (choose-page-path :open :default-path (notebook-current-path notebook))
      (if path
          (handler-case
              (progn
                (set-current-notebook (load-notebook path) *current-notebook-id*)
                (redirect-home (text :notebook-loaded (notebook-language *notebook*))))
            (error (condition)
              (bad-request-response (format nil "~A" condition))))
          (redirect-home (dialog-message reason language))))))

(defun handle-new-notebook ()
  (let* ((old-notebook (current-notebook))
         (language (notebook-language old-notebook)))
    (reset-evaluator)
    (set-current-notebook (make-notebook :title (text :new-notebook-title language)
                                         :language language)
                          *current-notebook-id*)
    (redirect-home)))

(defun handle-new-open-notebook ()
  (let* ((old-notebook (current-notebook))
         (language (notebook-language old-notebook))
         (notebook (make-notebook :title (text :new-notebook-title language)
                                  :language language)))
    (set-current-notebook notebook)
    (redirect-home)))

(defun handle-switch-notebook (request)
  (let ((id (param request "id")))
    (if (and id (gethash id *notebooks*))
        (progn
          (setf *current-notebook-id* id
                *notebook* (gethash id *notebooks*))
          (redirect-home))
        (bad-request-response "Unknown notebook."))))

(defun handle-run-all ()
  (let ((notebook (current-notebook)))
    (dolist (cell (tome.notebook:notebook-cells notebook))
      (when (eq (cell-type cell) :code)
        (evaluate-cell cell :execution-count (next-execution-count notebook))))
    (redirect-home (text :run-all-done (notebook-language notebook)))))

(defun handle-clear-outputs ()
  (let ((notebook (current-notebook)))
    (clear-notebook-outputs notebook)
    (redirect-home (text :clear-outputs-done (notebook-language notebook)))))

(defun handle-hide-outputs ()
  (let ((notebook (current-notebook)))
    (set-notebook-outputs-hidden notebook t)
    (redirect-home)))

(defun handle-show-outputs ()
  (let ((notebook (current-notebook)))
    (set-notebook-outputs-hidden notebook nil)
    (redirect-home)))

(defun handle-kernel-restart ()
  (let ((notebook (current-notebook)))
    (reset-evaluator)
    (clear-notebook-outputs notebook)
    (setf (notebook-execution-count notebook) 0)
    (redirect-home (text :kernel-restarted (notebook-language notebook)))))

(defun handle-kernel-restart-run-all ()
  (let ((notebook (current-notebook)))
    (reset-evaluator)
    (clear-notebook-outputs notebook)
    (setf (notebook-execution-count notebook) 0)
    (dolist (cell (tome.notebook:notebook-cells notebook))
      (when (eq (cell-type cell) :code)
        (evaluate-cell cell :execution-count (next-execution-count notebook))))
    (redirect-home (text :kernel-restarted-run-all (notebook-language notebook)))))

(defun handle-quicklisp-load (request)
  (let ((notebook (current-notebook)))
    (handler-case
        (let ((system-name (quickload-library (or (param request "system") ""))))
          (redirect-home (text :quicklisp-system-loaded
                               (notebook-language notebook)
                               system-name)))
      (error (condition)
        (redirect-home (format nil "~A" condition))))))

(defun safe-filename (name)
  (let ((clean
          (with-output-to-string (out)
            (loop for char across (or name "")
                  do (if (or (alphanumericp char)
                             (member char '(#\- #\_ #\.)))
                         (write-char char out)
                         (write-char #\_ out))))))
    (if (or (tome.util:blank-string-p clean)
            (string= clean ".")
            (string= clean ".."))
        "upload.txt"
        clean)))

(defun uploaded-file-path (filename)
  (merge-pathnames (safe-filename filename) *uploads-directory*))

(defun filename-extension (filename)
  (let ((dot (position #\. filename :from-end t)))
    (and dot (string-downcase (subseq filename (1+ dot))))))

(defun image-file-p (filename)
  (member (filename-extension filename) '("svg" "png" "jpg" "jpeg" "gif" "webp")
          :test #'string=))

(defun content-type-for-file (filename)
  (let ((extension (filename-extension filename)))
    (cond
      ((string= extension "svg") "image/svg+xml; charset=utf-8")
      ((string= extension "csv") "text/csv; charset=utf-8")
      ((string= extension "html") "text/html; charset=utf-8")
      ((string= extension "css") "text/css; charset=utf-8")
      (t "text/plain; charset=utf-8"))))

(defun handle-file-upload (request)
  (let* ((notebook (current-notebook))
         (filename (safe-filename (or (param request "filename") "upload.txt")))
         (content (or (param request "content") ""))
         (path (uploaded-file-path filename)))
    (tome.util:write-file-string path content)
    (when (image-file-p filename)
      (add-cell notebook
                :type :image
                :content (if (tome.util:string-prefix-p "data:image/" content)
                             content
                             (format nil "/files/~A" filename))))
    (redirect-home (text :file-uploaded (notebook-language notebook)))))

(defun handle-file-response (filename &key download-p)
  (let* ((filename (safe-filename filename))
         (path (uploaded-file-path filename)))
    (if (probe-file path)
        (typed-response (tome.util:read-file-string path)
                        (content-type-for-file filename)
                        200
                        (when download-p
                          `(("Content-Disposition" .
                             ,(format nil "attachment; filename=\"~A\"" filename)))))
        (not-found-response "File not found."))))

(defun session-directory ()
  (make-pathname :name nil :type nil :defaults *session-file*))

(defun session-notebook-path (id)
  (merge-pathnames (format nil "~A.page" id) (session-directory)))

(defun write-session-file (entries)
  (ensure-directories-exist *session-file*)
  (with-open-file (stream *session-file*
                          :direction :output
                          :if-exists :supersede
                          :if-does-not-exist :create
                          :external-format :utf-8)
    (let ((*print-pretty* t)
          (*print-readably* t))
      (write `(:tome-session
               :version 1
               :current-id ,*current-notebook-id*
               :notebooks ,entries)
             :stream stream)
      (terpri stream))))

(defun handle-save-session ()
  (ensure-notebook-store)
  (let ((entries nil))
    (maphash (lambda (id notebook)
               (let ((path (or (notebook-path notebook)
                               (session-notebook-path id))))
                 (save-notebook notebook path)
                 (push (list :id id :path (namestring path)) entries)))
             *notebooks*)
    (write-session-file (nreverse entries))
    (redirect-home (text :session-saved (notebook-language (current-notebook))))))

(defun handle-load-session ()
  (handler-case
      (with-open-file (stream *session-file* :direction :input :external-format :utf-8)
        (let* ((*read-eval* nil)
               (form (read stream))
               (payload (rest form))
               (entries (getf payload :notebooks))
               (current-id (getf payload :current-id)))
          (unless (eq (first form) :tome-session)
            (error "Unsupported session file."))
          (clrhash *notebooks*)
          (dolist (entry entries)
            (setf (gethash (getf entry :id) *notebooks*)
                  (load-notebook (getf entry :path))))
          (setf *current-notebook-id* (or current-id
                                          (getf (first entries) :id)))
          (ensure-notebook-store)
          (redirect-home (text :session-loaded
                               (notebook-language (current-notebook))))))
    (error (condition)
      (bad-request-response (format nil "~A" condition)))))

(defun handle-export-html ()
  (html-response (export-notebook-as-html (current-notebook))))

(defun handle-export-markdown ()
  (plain-response (export-notebook-as-markdown (current-notebook))))

(defun handle-export-latex ()
  (typed-response (export-notebook-as-latex (current-notebook))
                  "application/x-tex; charset=utf-8"))

(defun handle-export-pdf ()
  (typed-response (export-notebook-as-pdf (current-notebook))
                  "application/pdf"))

(defparameter *doc-pages*
  '("README.md"
    "getting-started.md"
    "core-concepts.md"
    "page-format.md"
    "modules-reference.md"
    "tools-reference.md"
    "examples-guide.md"))

(defun doc-directory (language)
  (ecase language
    (:en "doc-en/")
    (:pt-br "doc-ptbr/")))

(defun doc-language-from-path (path)
  (cond
    ((or (string= path "/docs/en")
         (tome.util:string-prefix-p "/docs/en/" path))
     :en)
    ((or (string= path "/docs/pt-br")
         (tome.util:string-prefix-p "/docs/pt-br/" path))
     :pt-br)))

(defun doc-page-from-path (path language)
  (let* ((prefix (ecase language
                   (:en "/docs/en/")
                   (:pt-br "/docs/pt-br/")))
         (name (if (string= path (subseq prefix 0 (1- (length prefix))))
                   "README.md"
                   (tome.http:url-decode (subseq path (length prefix))))))
    (cond
      ((or (null name) (tome.util:blank-string-p name)) "README.md")
      ((find name *doc-pages* :test #'string=) name)
      (t nil))))

(defun doc-link-prefix (language)
  (ecase language
    (:en "/docs/en/")
    (:pt-br "/docs/pt-br/")))

(defun doc-navigation-html (language current-page)
  (with-output-to-string (out)
    (write-string "<nav class=\"doc-nav\">" out)
    (dolist (page *doc-pages*)
      (format out "<a~A href=\"~A~A\">~A</a>"
              (if (string= page current-page) " class=\"active\"" "")
              (doc-link-prefix language)
              (tome.http:url-encode page)
              (tome.http:html-escape page)))
    (write-string "</nav>" out)))

(defun handle-docs (request)
  (let* ((path (request-path request))
         (language (doc-language-from-path path)))
    (unless language
      (return-from handle-docs (not-found-response)))
    (let* ((page (or (doc-page-from-path path language) "README.md"))
           (file (merge-pathnames
                  page
                  (merge-pathnames (doc-directory language) (uiop:getcwd)))))
      (unless (probe-file file)
        (return-from handle-docs (not-found-response "Documentation page not found.")))
      (html-response
       (with-output-to-string (out)
         (write-string "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">" out)
         (format out "<title>Tome docs - ~A</title>" (tome.http:html-escape page))
         (write-string "<link rel=\"stylesheet\" href=\"/style.css\"></head><body><main class=\"doc-page\">" out)
         (write-string (doc-navigation-html language page) out)
         (write-string "<article class=\"doc-article\">" out)
         (write-string (tome.markdown:markdown-to-html
                        (tome.util:read-file-string file))
                       out)
         (write-string "</article></main></body></html>" out))))))

(defun route (request)
  (let ((method (request-method request))
        (path (request-path request)))
    (cond
      ((and (string= method "GET") (string= path "/style.css"))
       (css-response (render-stylesheet)))
      ((and (string= method "GET") (string= path "/health"))
       (plain-response "ok"))
      ((and (string= method "POST") (string= path "/login"))
       (handle-login request))
      ((not (authorized-request-p request))
       (login-response))
      ((and (string= method "GET")
            (or (string= path "/docs/en")
                (string= path "/docs/pt-br")
                (tome.util:string-prefix-p "/docs/en/" path)
                (tome.util:string-prefix-p "/docs/pt-br/" path)))
       (handle-docs request))
      ((and (string= method "GET") (string= path "/"))
       (html-response
        (render-notebook-page (current-notebook)
                              :message (query-param request "message")
                              :open-notebooks (open-notebook-entries)
                              :current-notebook-id *current-notebook-id*
                              :sandbox-enabled-p tome.evaluator:*sandbox-enabled*
                              :auth-required-p (auth-required-p)
                              :search-query (query-param request "q"))))
      ((and (string= method "POST") (string= path "/settings"))
       (handle-settings request))
      ((and (string= method "POST") (string= path "/cell"))
       (handle-cell-action request))
      ((and (string= method "POST") (string= path "/cell/add"))
       (handle-add-cell request))
      ((and (string= method "POST") (string= path "/cell/paste"))
       (handle-paste-cell))
      ((and (string= method "POST") (string= path "/notebook/save"))
       (handle-save-notebook request))
      ((and (string= method "POST") (string= path "/notebook/save-as"))
       (handle-save-notebook-as))
      ((and (string= method "POST") (string= path "/notebook/checkpoint/save"))
       (handle-save-checkpoint))
      ((and (string= method "POST") (string= path "/notebook/checkpoint/restore"))
       (handle-restore-checkpoint))
      ((and (string= method "POST") (string= path "/notebook/load"))
       (handle-load-notebook request))
      ((and (string= method "POST") (string= path "/notebook/open"))
       (handle-open-notebook-dialog))
      ((and (string= method "POST") (string= path "/notebook/new"))
       (handle-new-notebook))
      ((and (string= method "POST") (string= path "/notebooks/new"))
       (handle-new-open-notebook))
      ((and (string= method "POST") (string= path "/notebooks/switch"))
       (handle-switch-notebook request))
      ((and (string= method "POST") (string= path "/notebook/run-all"))
       (handle-run-all))
      ((and (string= method "POST") (string= path "/notebook/clear-outputs"))
       (handle-clear-outputs))
      ((and (string= method "POST") (string= path "/notebook/hide-outputs"))
       (handle-hide-outputs))
      ((and (string= method "POST") (string= path "/notebook/show-outputs"))
       (handle-show-outputs))
      ((and (string= method "POST") (string= path "/kernel/restart"))
       (handle-kernel-restart))
      ((and (string= method "POST") (string= path "/kernel/restart-run-all"))
       (handle-kernel-restart-run-all))
      ((and (string= method "POST") (string= path "/quicklisp/load"))
       (handle-quicklisp-load request))
      ((and (string= method "POST") (string= path "/files/upload"))
       (handle-file-upload request))
      ((and (string= method "GET") (string= path "/files/download"))
       (handle-file-response (or (query-param request "name") "")
                             :download-p t))
      ((and (string= method "GET")
            (tome.util:string-prefix-p "/files/" path))
       (handle-file-response
        (tome.http:url-decode (subseq path (length "/files/")))))
      ((and (string= method "POST") (string= path "/session/save"))
       (handle-save-session))
      ((and (string= method "POST") (string= path "/session/load"))
       (handle-load-session))
      ((and (string= method "GET") (string= path "/export/html"))
       (handle-export-html))
      ((and (string= method "GET") (string= path "/export/markdown"))
       (handle-export-markdown))
      ((and (string= method "GET") (string= path "/export/latex"))
       (handle-export-latex))
      ((and (string= method "GET") (string= path "/export/pdf"))
       (handle-export-pdf))
      (t
       (not-found-response)))))

(defun start-tome (&key (host "127.0.0.1") (port 4242) (language :en) notebook-path
                     auth-token
                     (sandbox-enabled tome.evaluator:*sandbox-enabled*)
                     (evaluation-timeout-seconds
                      tome.evaluator:*evaluation-timeout-seconds*))
  (ensure-quicklisp-loaded)
  (setf *auth-token* (or auth-token (uiop:getenv "TOME_AUTH_TOKEN"))
        tome.evaluator:*sandbox-enabled* sandbox-enabled
        tome.evaluator:*evaluation-timeout-seconds* evaluation-timeout-seconds)
  (when (and (not (localhost-host-p host))
             (not (auth-required-p)))
    (error "Set --auth-token or TOME_AUTH_TOKEN before exposing Tome beyond localhost."))
  (clrhash *notebooks*)
  (setf *current-notebook-id* nil
        *notebook*
        (if notebook-path
            (load-notebook notebook-path)
            (make-notebook :title (text :new-notebook-title language)
                           :language language)))
  (set-current-notebook *notebook*)
  (start-http-server #'route :host host :port port)
  (format t "~&Tome is running at http://~A:~D/~%" host port)
  (when (auth-required-p)
    (format t "Authentication is enabled. Use TOME_AUTH_TOKEN or the token passed to START-TOME.~%"))
  (format t "Press Ctrl+C to stop the process.~%")
  (values host port))

(defun stop-tome ()
  (stop-http-server))

(defun option-value (arguments option &optional default)
  (let ((position (position option arguments :test #'string=)))
    (if (and position (< (1+ position) (length arguments)))
        (nth (1+ position) arguments)
        default)))

(defun main ()
  (handler-case
      (unwind-protect
           (let* ((arguments (rest sb-ext:*posix-argv*))
                  (host (option-value arguments "--host" "127.0.0.1"))
                  (port (parse-integer (option-value arguments "--port" "4242")))
                  (language (normalize-language (option-value arguments "--language" "en")))
                  (notebook-path (option-value arguments "--notebook"))
                  (auth-token (option-value arguments "--auth-token")))
             (start-tome :host host
                         :port port
                         :language language
                         :notebook-path notebook-path
                         :auth-token auth-token)
             (loop (sleep 3600)))
        (stop-tome))
    (sb-sys:interactive-interrupt ()
      (format t "~&Tome stopped.~%")
      (finish-output)
      (sb-ext:exit :code 0))))
