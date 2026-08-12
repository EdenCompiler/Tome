(in-package #:tome.render)

(defun selected-attribute (expected actual)
  (if (eq expected actual) " selected" ""))

(defun status-class (status)
  (ecase status
    (:idle "status-idle")
    (:ok "status-ok")
    (:error "status-error")))

(defun render-language-options (language)
  (with-output-to-string (out)
    (dolist (candidate (supported-languages))
      (format out "<option value=\"~A\"~A>~A</option>"
              (string-downcase (symbol-name candidate))
              (selected-attribute candidate language)
              (html-escape (language-label candidate))))))

(defun cell-type-label (type language)
  (case type
    (:code (text :code language))
    (:markdown (text :markdown language))
    (:raw (text :raw language))
    (:section (text :section language))
    (:bibliography (text :bibliography language))
    (:image (text :image language))
    (:plot (text :plot language))
    (t (tome.plugins:cell-type-label
        type
        language
        (string-capitalize (symbol-name type))))))

(defun render-type-options (type language)
  (with-output-to-string (out)
    (dolist (candidate (list-cell-types))
      (format out "<option value=\"~(~A~)\"~A>~A</option>"
              candidate
              (selected-attribute candidate type)
              (html-escape (cell-type-label candidate language))))))

(defun render-message (message)
  (when message
    (format nil "<div class=\"message\">~A</div>" (html-escape message))))

(defun render-markdown-preview (content language)
  (format nil "<div class=\"markdown-preview\" aria-label=\"~A\">~A</div>"
          (html-escape (text :preview language))
          (markdown-to-html content)))

(defun cell-input-prompt (cell language)
  (case (cell-type cell)
    (:code (format nil "In [~A]:" (or (cell-execution-count cell) " ")))
    (:raw (format nil "~A [~D]:" (text :raw language) (cell-id cell)))
    (:section (format nil "~A [~D]:" (text :section language) (cell-id cell)))
    (:bibliography (format nil "~A [~D]:" (text :bibliography language) (cell-id cell)))
    (:image (format nil "~A [~D]:" (text :image language) (cell-id cell)))
    (:plot (format nil "~A [~D]:" (text :plot language) (cell-id cell)))
    (t (format nil "~A [~D]:" (text :markdown language) (cell-id cell)))))

(defun render-cell-preview (cell language)
  (case (cell-type cell)
    (:markdown
     (render-markdown-preview (cell-content cell) language))
    (:section
     (format nil "<div class=\"markdown-preview\"><h2>~A</h2></div>"
             (html-escape (cell-content cell))))
    (:bibliography
     (render-markdown-preview (cell-content cell) language))
    (:raw
     (format nil "<pre class=\"raw-preview\">~A</pre>"
             (html-escape (cell-content cell))))
    (:image
     (render-image-cell (cell-content cell)))
    (:plot
     (render-plot-cell (cell-content cell)))
    (t
     (or (render-plugin-cell cell language) ""))
    ))

(defun render-output-area (cell language)
  (with-output-to-string (out)
    (let ((preview (render-cell-preview cell language))
          (has-output (or (plusp (length (cell-output cell)))
                          (cell-error-message cell))))
      (unless (string= preview "")
        (format out "<div class=\"cell-result preview-result\"><div class=\"cell-prompt muted-prompt\"></div><div class=\"result-body\">~A</div></div>"
                preview))
      (when has-output
        (format out "<div class=\"cell-result\"><div class=\"cell-prompt output-prompt\">Out [~A]:</div><div class=\"result-body\">"
                (or (cell-execution-count cell) " "))
        (if (cell-output-hidden-p cell)
            (format out "<pre class=\"cell-output muted\">~A</pre>"
                    (html-escape (text :output-hidden language)))
            (progn
              (if (plusp (length (cell-output cell)))
                  (format out "<pre class=\"cell-output\">~A</pre>"
                          (html-escape (cell-output cell)))
                  (format out "<pre class=\"cell-output muted\">~A</pre>"
                          (html-escape (text :empty-output language))))
              (when (cell-error-message cell)
                (format out "<pre class=\"cell-error\">~A</pre>"
                        (html-escape (cell-error-message cell))))))
        (write-string "</div></div>" out)))))

(defun render-cell-button (out action label &key primary danger)
  (let ((class (cond (primary "primary")
                     (danger "danger")
                     (t nil))))
    (format out "<button~@[ class=\"~A\"~] type=\"submit\" name=\"action\" value=\"~A\">~A</button>"
            class
            (html-escape action)
            (html-escape label))))

(defun render-cell (cell language)
  (with-output-to-string (out)
    (format out "<section id=\"cell-~D\" class=\"notebook-cell ~A cell-kind-~(~A~)\" tabindex=\"0\" data-cell-id=\"~D\" data-cell-type=\"~(~A~)\">"
            (cell-id cell)
            (status-class (cell-status cell))
            (cell-type cell)
            (cell-id cell)
            (cell-type cell))
    (write-string "<form class=\"cell-form\" method=\"post\" action=\"/cell\">" out)
    (format out "<input type=\"hidden\" name=\"id\" value=\"~D\">" (cell-id cell))
    (format out "<div class=\"cell-prompt input-prompt\">~A</div>"
            (html-escape (cell-input-prompt cell language)))
    (write-string "<div class=\"cell-body\">" out)
    (write-string "<div class=\"cell-toolbar-inline\">" out)
    (format out "<label class=\"cell-type-picker\"><span>~A</span><select name=\"type\">~A</select></label>"
            (html-escape (text :cell-type language))
            (render-type-options (cell-type cell) language))
    (format out "<label class=\"cell-tags\"><span>~A</span><input name=\"tags\" value=\"~A\" placeholder=\"draft, figure\"></label>"
            (html-escape (text :tags language))
            (html-escape (cell-tags->string cell)))
    (write-string "<div class=\"cell-actions primary-actions\">" out)
    (render-cell-button out "save" (text :update language))
    (when (eq (cell-type cell) :code)
      (render-cell-button out "run" (text :run language) :primary t))
    (render-cell-button out "run-above" (text :run-above language))
    (render-cell-button out "run-below" (text :run-below language))
    (write-string "</div><div class=\"cell-actions edit-actions\">" out)
    (render-cell-button out "insert-above" (text :insert-above language))
    (render-cell-button out "add-below" (text :add-below language))
    (render-cell-button out "copy" (text :copy language))
    (render-cell-button out "cut" (text :cut language))
    (render-cell-button out "paste-below" (text :paste-below language))
    (render-cell-button out "duplicate" (text :duplicate language))
    (render-cell-button out "up" (text :move-up language))
    (render-cell-button out "down" (text :move-down language))
    (render-cell-button out
                        "toggle-output"
                        (text (if (cell-output-hidden-p cell)
                                  :show-output
                                  :hide-output)
                              language))
    (render-cell-button out "delete" (text :delete language) :danger t)
    (write-string "</div></div>" out)
    (write-string "<div class=\"input-area\">" out)
    (format out "<textarea name=\"content\" spellcheck=\"false\">~A</textarea>"
            (html-escape (cell-content cell)))
    (write-string "</div>" out)
    (write-string "</div></form>" out)
    (write-string (render-output-area cell language) out)
    (write-string "</section>" out)))

(defun current-notebook-path (notebook)
  (or (notebook-path notebook) tome.notebook:*default-notebook-file*))

(defun render-menu-post (action label &key path type)
  (with-output-to-string (out)
    (format out "<form method=\"post\" action=\"~A\">" (html-escape action))
    (when path
      (format out "<input type=\"hidden\" name=\"path\" value=\"~A\">"
              (html-escape (namestring path))))
    (when type
      (format out "<input type=\"hidden\" name=\"type\" value=\"~(~A~)\">" type))
    (format out "<button class=\"menu-action\" type=\"submit\">~A</button>"
            (html-escape label))
    (write-string "</form>" out)))

(defun render-menu-link (target label)
  (format nil "<a class=\"menu-link\" href=\"~A\">~A</a>"
          (html-escape target)
          (html-escape label)))

(defun render-menu-item (label body)
  (format nil "<details class=\"menu-item\"><summary>~A</summary><div class=\"menu-panel\">~A</div></details>"
          (html-escape label)
          body))

(defun render-file-menu (notebook language)
  (declare (ignore notebook))
  (render-menu-item
   (text :file language)
   (with-output-to-string (out)
     (write-string (render-menu-post "/notebook/new" (text :new-pages language)) out)
     (write-string (render-menu-post "/notebooks/new" (text :new-tab language)) out)
     (write-string (render-menu-post "/notebook/save" (text :save-current language)) out)
     (write-string (render-menu-post "/notebook/save-as" (text :save-as language)) out)
     (write-string (render-menu-post "/notebook/checkpoint/save"
                                     (text :save-checkpoint language))
                   out)
     (write-string (render-menu-post "/notebook/checkpoint/restore"
                                     (text :restore-checkpoint language))
                   out)
     (write-string (render-menu-post "/notebook/open" (text :open-page language)) out)
     (write-string (render-menu-post "/session/save" (text :save-session language))
                   out)
     (write-string (render-menu-post "/session/load" (text :load-session language))
                   out))))

(defun render-insert-menu (language)
  (render-menu-item
   (text :insert language)
   (with-output-to-string (out)
     (write-string (render-menu-post "/cell/add" (text :add-code language) :type :code) out)
     (write-string (render-menu-post "/cell/add" (text :add-markdown language) :type :markdown) out)
     (write-string (render-menu-post "/cell/add" (text :add-raw language) :type :raw) out)
     (write-string (render-menu-post "/cell/add" (text :add-section language) :type :section) out)
     (write-string (render-menu-post "/cell/add" (text :add-bibliography language) :type :bibliography) out)
     (write-string (render-menu-post "/cell/add" (text :add-image language) :type :image) out)
     (write-string (render-menu-post "/cell/add" (text :add-plot language) :type :plot) out)
     (write-string (render-menu-post "/cell/paste" (text :paste language)) out))))

(defun render-edit-menu (language)
  (render-menu-item
   (text :edit language)
   (with-output-to-string (out)
     (write-string (render-menu-post "/cell/paste" (text :paste language)) out)
     (write-string (render-menu-post "/notebook/clear-outputs" (text :clear-outputs language)) out)
     (write-string (render-menu-post "/notebook/hide-outputs" (text :hide-outputs language)) out)
     (write-string (render-menu-post "/notebook/show-outputs" (text :show-outputs language)) out))))

(defun render-cell-menu (language)
  (render-menu-item
   (text :cell language)
   (with-output-to-string (out)
     (write-string (render-menu-post "/notebook/run-all" (text :run-all language)) out)
     (write-string (render-menu-post "/notebook/clear-outputs" (text :clear-outputs language)) out)
     (write-string (render-menu-post "/notebook/hide-outputs" (text :hide-outputs language)) out)
     (write-string (render-menu-post "/notebook/show-outputs" (text :show-outputs language)) out))))

(defun render-kernel-menu (language)
  (render-menu-item
   (text :kernel language)
   (with-output-to-string (out)
     (write-string (render-menu-post "/kernel/restart" (text :kernel-restart language)) out)
     (write-string (render-menu-post "/kernel/restart-run-all"
                                     (text :kernel-restart-run-all language))
                   out))))

(defun render-view-menu (language)
  (render-menu-item
   (text :view language)
   (with-output-to-string (out)
     (write-string (render-menu-link "#paper-panel" (text :paper-panel language)) out)
     (write-string (render-menu-link "#files-panel" (text :files language)) out)
     (write-string (render-menu-link "#toc-panel" (text :table-of-contents language)) out)
     (write-string (render-menu-link "#search-panel" (text :search language)) out)
     (write-string (render-menu-link "#statistics-panel" (text :statistics language)) out)
     (write-string (render-menu-link "#cells" (text :cell language)) out))))

(defun render-export-menu (language)
  (render-menu-item
   (text :export language)
   (with-output-to-string (out)
     (write-string (render-menu-link "/export/html" (text :export-html language)) out)
     (write-string (render-menu-link "/export/markdown" (text :export-markdown language)) out)
     (write-string (render-menu-link "/export/latex" (text :export-latex language)) out)
     (write-string (render-menu-link "/export/pdf" (text :export-pdf language)) out))))

(defun render-help-menu (language)
  (render-menu-item
   (text :help language)
   (with-output-to-string (out)
     (write-string (render-menu-link "/docs/en" (text :english-docs language)) out)
     (write-string (render-menu-link "/docs/pt-br" (text :portuguese-docs language)) out))))

(defun render-menu-bar (notebook language)
  (with-output-to-string (out)
    (write-string "<nav class=\"menu-bar\">" out)
    (write-string (render-file-menu notebook language) out)
    (write-string (render-edit-menu language) out)
    (write-string (render-view-menu language) out)
    (write-string (render-insert-menu language) out)
    (write-string (render-cell-menu language) out)
    (write-string (render-kernel-menu language) out)
    (write-string (render-export-menu language) out)
    (write-string (render-help-menu language) out)
    (write-string "</nav>" out)))

(defun render-toolbar-post (action label &key type primary)
  (with-output-to-string (out)
    (format out "<form class=\"toolbar-form\" method=\"post\" action=\"~A\">"
            (html-escape action))
    (when type
      (format out "<input type=\"hidden\" name=\"type\" value=\"~(~A~)\">" type))
    (format out "<button~A type=\"submit\">~A</button>"
            (if primary " class=\"primary\"" "")
            (html-escape label))
    (write-string "</form>" out)))

(defun render-add-cell-buttons (language)
  (with-output-to-string (out)
    (write-string "<div class=\"toolbar-section\">" out)
    (write-string (render-toolbar-post "/cell/add" (text :add-code language) :type :code) out)
    (write-string (render-toolbar-post "/cell/add" (text :add-markdown language) :type :markdown) out)
    (write-string (render-toolbar-post "/cell/add" (text :add-raw language) :type :raw) out)
    (write-string (render-toolbar-post "/cell/add" (text :add-section language) :type :section) out)
    (write-string (render-toolbar-post "/cell/add" (text :add-bibliography language) :type :bibliography) out)
    (write-string (render-toolbar-post "/cell/add" (text :add-image language) :type :image) out)
    (write-string (render-toolbar-post "/cell/add" (text :add-plot language) :type :plot) out)
    (write-string "</div>" out)))

(defun render-storage-toolbar (notebook language)
  (with-output-to-string (out)
    (let ((path (current-notebook-path notebook)))
      (write-string "<div class=\"toolbar-section path-toolbar\">" out)
      (format out "<span class=\"current-path\">~A</span>"
              (html-escape (namestring path)))
      (write-string (render-toolbar-post "/notebook/save" (text :save language) :primary t) out)
      (write-string (render-toolbar-post "/notebook/save-as" (text :save-as language)) out)
      (write-string (render-toolbar-post "/notebook/open" (text :open-page language)) out)
      (write-string "</div>" out))))

(defun render-export-buttons (language)
  (with-output-to-string (out)
    (write-string "<div class=\"toolbar-section export-toolbar\">" out)
    (format out "<a class=\"button\" href=\"/export/html\" target=\"_blank\" rel=\"noreferrer\">~A</a>"
            (html-escape (text :export-html language)))
    (format out "<a class=\"button\" href=\"/export/markdown\" target=\"_blank\" rel=\"noreferrer\">~A</a>"
            (html-escape (text :export-markdown language)))
    (format out "<a class=\"button\" href=\"/export/latex\" target=\"_blank\" rel=\"noreferrer\">~A</a>"
            (html-escape (text :export-latex language)))
    (format out "<a class=\"button\" href=\"/export/pdf\" target=\"_blank\" rel=\"noreferrer\">~A</a>"
            (html-escape (text :export-pdf language)))
    (write-string "</div>" out)))

(defun quicklisp-status-label (status language)
  (ecase status
    (:loaded (text :quicklisp-loaded language))
    (:installed (text :quicklisp-installed language))
    (:missing (text :quicklisp-missing language))
    (:error (text :quicklisp-error language))))

(defun render-quicklisp-toolbar (language)
  (let ((status (quicklisp-status)))
    (with-output-to-string (out)
      (write-string "<form class=\"toolbar-section quicklisp-toolbar\" method=\"post\" action=\"/quicklisp/load\">" out)
      (format out "<span class=\"status-badge status-~(~A~)\">~A: ~A</span>"
              status
              (html-escape (text :quicklisp language))
              (html-escape (quicklisp-status-label status language)))
      (format out "<input name=\"system\" placeholder=\"cl-ppcre\" aria-label=\"~A\">"
              (html-escape (text :quicklisp-system language)))
      (format out "<button type=\"submit\">~A</button>"
              (html-escape (text :quicklisp-load language)))
      (write-string "</form>" out))))

(defun render-notebook-toolbar (notebook language)
  (with-output-to-string (out)
    (write-string "<div class=\"notebook-toolbar\">" out)
    (write-string (render-storage-toolbar notebook language) out)
    (write-string (render-add-cell-buttons language) out)
    (write-string "<div class=\"toolbar-section\">" out)
    (write-string (render-toolbar-post "/notebook/run-all" (text :run-all language) :primary t) out)
    (write-string (render-toolbar-post "/kernel/restart" (text :kernel-restart language)) out)
    (write-string (render-toolbar-post "/kernel/restart-run-all" (text :kernel-restart-run-all language)) out)
    (write-string (render-toolbar-post "/notebook/clear-outputs" (text :clear-outputs language)) out)
    (write-string "</div>" out)
    (write-string (render-quicklisp-toolbar language) out)
    (write-string (render-export-buttons language) out)
    (write-string "</div>" out)))

(defun render-open-notebooks (entries current-id language)
  (when entries
    (with-output-to-string (out)
      (write-string "<div class=\"notebook-tabs\" aria-label=\"" out)
      (write-string (html-escape (text :notebooks language)) out)
      (write-string "\">" out)
      (dolist (entry entries)
        (destructuring-bind (&key id title path) entry
          (declare (ignore path))
          (format out "<form method=\"post\" action=\"/notebooks/switch\" class=\"notebook-tab-form\"><input type=\"hidden\" name=\"id\" value=\"~A\"><button class=\"notebook-tab~A\" type=\"submit\">~A</button></form>"
                  (html-escape id)
                  (if (string= id current-id) " active" "")
                  (html-escape title))))
      (write-string "</div>" out))))

(defun render-paper-panel (notebook language)
  (with-output-to-string (out)
    (format out "<details id=\"paper-panel\" class=\"notebook-details\"><summary>~A</summary>"
            (html-escape (text :paper language)))
    (write-string "<form class=\"paper-form\" method=\"post\" action=\"/settings\">" out)
    (format out "<label><span>~A</span><input name=\"title\" value=\"~A\"></label>"
            (html-escape (text :title language))
            (html-escape (notebook-title notebook)))
    (format out "<label><span>~A</span><input name=\"authors\" value=\"~A\"></label>"
            (html-escape (text :authors language))
            (html-escape (notebook-authors notebook)))
    (format out "<label><span>~A</span><select name=\"language\">~A</select></label>"
            (html-escape (text :language language))
            (render-language-options language))
    (format out "<label class=\"wide-field\"><span>~A</span><textarea name=\"abstract\">~A</textarea></label>"
            (html-escape (text :abstract language))
            (html-escape (notebook-abstract notebook)))
    (format out "<label class=\"wide-field\"><span>~A</span><input name=\"keywords\" value=\"~A\"></label>"
            (html-escape (text :keywords language))
            (html-escape (notebook-keywords notebook)))
    (format out "<button class=\"primary\" type=\"submit\">~A</button>"
            (html-escape (text :save language)))
    (write-string "</form></details>" out)))

(defun render-files-panel (language)
  (with-output-to-string (out)
    (format out "<details id=\"files-panel\" class=\"notebook-details\"><summary>~A</summary>"
            (html-escape (text :files language)))
    (write-string "<form class=\"file-form\" method=\"post\" action=\"/files/upload\">" out)
    (format out "<label><span>~A</span><input name=\"filename\" id=\"upload-filename\" placeholder=\"figure.svg\"></label>"
            (html-escape (text :filename language)))
    (format out "<label><span>~A</span><input type=\"file\" data-upload-picker=\"true\"></label>"
            (html-escape (text :choose-file language)))
    (format out "<label class=\"wide-field\"><span>~A</span><textarea name=\"content\" id=\"upload-content\" spellcheck=\"false\"></textarea></label>"
            (html-escape (text :upload-content language)))
    (format out "<button class=\"primary\" type=\"submit\">~A</button>"
            (html-escape (text :file-upload language)))
    (write-string "</form>" out)
    (write-string "<form class=\"file-form file-download-form\" method=\"get\" action=\"/files/download\">" out)
    (format out "<label><span>~A</span><input name=\"name\" placeholder=\"figure.svg\"></label>"
            (html-escape (text :filename language)))
    (format out "<button type=\"submit\">~A</button>"
            (html-escape (text :download language)))
    (write-string "</form></details>" out)))

(defun render-toc-panel (notebook language)
  (with-output-to-string (out)
    (let ((headings (notebook-headings notebook)))
      (format out "<section id=\"toc-panel\" class=\"side-panel\"><h2>~A</h2>"
              (html-escape (text :table-of-contents language)))
      (if headings
          (progn
            (write-string "<ol class=\"toc-list\">" out)
            (dolist (heading headings)
              (format out "<li class=\"toc-level-~D\"><a href=\"#cell-~D\">~A</a></li>"
                      (getf heading :level)
                      (getf heading :cell-id)
                      (html-escape (getf heading :title))))
            (write-string "</ol>" out))
          (format out "<p class=\"empty-panel\">~A</p>"
                  (html-escape (text :no-headings language))))
      (write-string "</section>" out))))

(defun render-search-panel (notebook language query)
  (with-output-to-string (out)
    (let* ((query (or query ""))
           (matches (search-notebook notebook query)))
      (format out "<section id=\"search-panel\" class=\"side-panel\"><h2>~A</h2>"
              (html-escape (text :search language)))
      (write-string "<form class=\"search-form\" method=\"get\" action=\"/\">" out)
      (format out "<input name=\"q\" value=\"~A\" placeholder=\"~A\" aria-label=\"~A\">"
              (html-escape query)
              (html-escape (text :search-placeholder language))
              (html-escape (text :search language)))
      (format out "<button type=\"submit\">~A</button>"
              (html-escape (text :search language)))
      (write-string "</form>" out)
      (when (not (tome.util:blank-string-p query))
        (format out "<p class=\"match-count\">~D ~A</p>"
                (length matches)
                (html-escape (text :matches language)))
        (when matches
          (write-string "<ol class=\"search-results\">" out)
          (dolist (match matches)
            (format out "<li><a href=\"#cell-~D\">~A ~D</a><span>~A</span></li>"
                    (getf match :cell-id)
                    (html-escape (cell-type-label (getf match :type) language))
                    (getf match :cell-id)
                    (html-escape (getf match :snippet))))
          (write-string "</ol>" out)))
      (write-string "</section>" out))))

(defun render-statistic (out label value)
  (format out "<div class=\"stat-item\"><span>~A</span><strong>~A</strong></div>"
          (html-escape label)
          value))

(defun render-statistics-panel (notebook language)
  (with-output-to-string (out)
    (let ((statistics (notebook-statistics notebook)))
      (format out "<section id=\"statistics-panel\" class=\"side-panel\"><h2>~A</h2><div class=\"stats-grid\">"
              (html-escape (text :statistics language)))
      (render-statistic out (text :cells language) (getf statistics :cells))
      (render-statistic out (text :code-cells language) (getf statistics :code-cells))
      (render-statistic out (text :markdown-cells language) (getf statistics :markdown-cells))
      (render-statistic out (text :raw-cells language) (getf statistics :raw-cells))
      (render-statistic out (text :media-cells language) (getf statistics :media-cells))
      (render-statistic out (text :words language) (getf statistics :word-count))
      (render-statistic out (text :headings language) (getf statistics :headings))
      (render-statistic out (text :tags language) (getf statistics :tags))
      (write-string "</div></section>" out))))

(defun render-side-panels (notebook language search-query)
  (with-output-to-string (out)
    (write-string "<aside class=\"notebook-sidecar\">" out)
    (write-string (render-toc-panel notebook language) out)
    (write-string (render-search-panel notebook language search-query) out)
    (write-string (render-statistics-panel notebook language) out)
    (write-string "</aside>" out)))

(defun render-format-panel (notebook language &key sandbox-enabled-p auth-required-p)
  (with-output-to-string (out)
    (format out "<div class=\"format-strip\"><span>~A</span><strong>Tome v~D (.page)</strong><span>~A</span><span>~A: ~A</span><span>Auth: ~A</span></div>"
            (html-escape (text :file-format language))
            (notebook-format-version notebook)
            (html-escape (text :trusted language))
            (html-escape (text :sandbox language))
            (if sandbox-enabled-p "on" "off")
            (if auth-required-p "on" "off"))))

(defun render-status-strip (notebook language)
  (let ((statistics (notebook-statistics notebook)))
    (format nil "<div class=\"notebook-status-strip\"><span class=\"mode-badge\" id=\"mode-badge\">~A</span><span id=\"selected-cell-label\">~A -</span><span>~D ~A</span><span>SBCL</span><span class=\"server-status server-online\" id=\"server-status\">~A</span></div>"
            (html-escape (text :command-mode language))
            (html-escape (text :selected-cell language))
            (getf statistics :cells)
            (html-escape (text :cells language))
            (html-escape (text :server-online language)))))

(defun render-notebook-header (notebook language &key open-notebooks current-notebook-id)
  (with-output-to-string (out)
    (write-string "<header class=\"notebook-header\">" out)
    (write-string "<div class=\"brand-row\"><div class=\"brand-mark\">Tome</div>" out)
    (format out "<div class=\"kernel-state\"><span>SBCL</span><span>~A</span></div></div>"
            (html-escape (text :trusted language)))
    (write-string (render-menu-bar notebook language) out)
    (let ((tabs (render-open-notebooks open-notebooks current-notebook-id language)))
      (when tabs
        (write-string tabs out)))
    (write-string "<div class=\"title-row\">" out)
    (format out "<h1>~A</h1>" (html-escape (notebook-title notebook)))
    (format out "<span>~A</span>" (html-escape (text :subtitle language)))
    (write-string "</div>" out)
    (write-string (render-notebook-toolbar notebook language) out)
    (write-string "</header>" out)))

(defun js-string (text)
  (with-output-to-string (out)
    (loop for char across (princ-to-string (or text ""))
          do (case char
               (#\\ (write-string "\\\\" out))
               (#\" (write-string "\\\"" out))
               (#\Newline (write-string "\\n" out))
               (#\Return)
               (t (write-char char out))))))

(defun render-client-script (language)
  (format nil "<script>
(function () {
  var labels = {
    command: \"~A\",
    edit: \"~A\",
    selected: \"~A\",
    serverOnline: \"~A\",
    serverOffline: \"~A\",
    sending: \"~A\"
  };
  var selectedCell = null;
  var mode = \"command\";
  var lastD = 0;

  function allCells() {
    return Array.prototype.slice.call(document.querySelectorAll(\".notebook-cell\"));
  }

  function setMode(nextMode) {
    mode = nextMode;
    document.body.dataset.mode = mode;
    var badge = document.getElementById(\"mode-badge\");
    if (badge) {
      badge.textContent = mode === \"edit\" ? labels.edit : labels.command;
    }
  }

  function updateSelectionLabel() {
    var label = document.getElementById(\"selected-cell-label\");
    if (label) {
      label.textContent = labels.selected + \" \" + (selectedCell ? selectedCell.dataset.cellId : \"-\");
    }
  }

  function selectCell(cell, scroll) {
    if (!cell) {
      return;
    }
    if (selectedCell) {
      selectedCell.classList.remove(\"selected-cell\");
    }
    selectedCell = cell;
    selectedCell.classList.add(\"selected-cell\");
    updateSelectionLabel();
    if (scroll) {
      selectedCell.scrollIntoView({block: \"nearest\"});
    }
  }

  function selectedForm() {
    return selectedCell ? selectedCell.querySelector(\"form.cell-form\") : null;
  }

  function clickCellAction(action) {
    var form = selectedForm();
    if (!form) {
      return false;
    }
    var button = form.querySelector(\"button[name='action'][value='\" + action + \"']\");
    if (button) {
      button.click();
      return true;
    }
    return false;
  }

  function saveNotebook() {
    var button = document.querySelector(\"form[action='/notebook/save'] button\");
    if (button) {
      button.click();
    }
  }

  function moveSelection(delta) {
    var cells = allCells();
    if (!cells.length) {
      return;
    }
    var index = selectedCell ? cells.indexOf(selectedCell) : 0;
    var next = Math.max(0, Math.min(cells.length - 1, index + delta));
    selectCell(cells[next], true);
    setMode(\"command\");
  }

  function focusEditor() {
    if (!selectedCell) {
      selectCell(allCells()[0], false);
    }
    var editor = selectedCell && selectedCell.querySelector(\"textarea[name='content']\");
    if (editor) {
      editor.focus();
      setMode(\"edit\");
    }
  }

  function setCellType(type) {
    var form = selectedForm();
    if (!form) {
      return;
    }
    var picker = form.querySelector(\"select[name='type']\");
    if (picker) {
      picker.value = type;
      clickCellAction(\"save\");
    }
  }

  function setServerStatus(online) {
    document.body.dataset.server = online ? \"online\" : \"offline\";
    var status = document.getElementById(\"server-status\");
    if (status) {
      status.textContent = online ? labels.serverOnline : labels.serverOffline;
      status.classList.toggle(\"server-online\", online);
      status.classList.toggle(\"server-offline\", !online);
    }
  }

  function checkServer() {
    if (!window.fetch) {
      return;
    }
    fetch(\"/health?ts=\" + Date.now(), {cache: \"no-store\"})
      .then(function (response) {
        setServerStatus(response.ok);
      })
      .catch(function () {
        setServerStatus(false);
      });
  }

  function appendFormValue(data, name, value) {
    if (name) {
      data.append(name, value == null ? \"\" : value);
    }
  }

  function formPayload(form, submitter) {
    var data = new URLSearchParams();
    Array.prototype.forEach.call(form.elements, function (element) {
      if (!element.name || element.disabled) {
        return;
      }
      if ((element.type === \"submit\" || element.type === \"button\") && element !== submitter) {
        return;
      }
      if ((element.type === \"checkbox\" || element.type === \"radio\") && !element.checked) {
        return;
      }
      if (element.type === \"file\") {
        return;
      }
      appendFormValue(data, element.name, element.value);
    });
    if (submitter && submitter.name && !data.has(submitter.name)) {
      appendFormValue(data, submitter.name, submitter.value);
    }
    return data;
  }

  function submitPostForm(event) {
    var form = event.target;
    if (!window.fetch || !form.matches(\"form\") || form.method.toLowerCase() !== \"post\") {
      return;
    }
    event.preventDefault();
    var submitter = event.submitter || document.activeElement;
    var button = submitter && submitter.tagName === \"BUTTON\" ? submitter : form.querySelector(\"button[type='submit'], button:not([type])\");
    var originalText = button ? button.textContent : \"\";
    if (button) {
      button.disabled = true;
      button.textContent = labels.sending;
    }
    fetch(form.action, {
      method: \"POST\",
      headers: {\"Content-Type\": \"application/x-www-form-urlencoded;charset=UTF-8\"},
      body: formPayload(form, submitter)
    }).then(function (response) {
      setServerStatus(true);
      if (response.redirected) {
        window.location.href = response.url;
        return null;
      }
      return response.text().then(function (body) {
        document.open();
        document.write(body);
        document.close();
      });
    }).catch(function () {
      setServerStatus(false);
      if (button) {
        button.disabled = false;
        button.textContent = originalText;
      }
    });
  }

  function wireFilePickers() {
    Array.prototype.forEach.call(document.querySelectorAll(\"input[data-upload-picker]\"), function (picker) {
      picker.addEventListener(\"change\", function () {
        var file = picker.files && picker.files[0];
        var form = picker.closest(\"form\");
        var filename = form && form.querySelector(\"input[name='filename']\");
        var content = form && form.querySelector(\"textarea[name='content']\");
        if (!file) {
          return;
        }
        if (filename) {
          filename.value = file.name;
        }
        if (content && window.FileReader) {
          var reader = new FileReader();
          reader.onload = function () {
            content.value = String(reader.result || \"\");
          };
          if (file.type && file.type.indexOf(\"image/\") === 0 && file.type !== \"image/svg+xml\") {
            reader.readAsDataURL(file);
          } else {
            reader.readAsText(file);
          }
        }
      });
    });
  }

  document.addEventListener(\"click\", function (event) {
    var cell = event.target.closest(\".notebook-cell\");
    if (cell) {
      selectCell(cell, false);
    }
  });

  document.addEventListener(\"focusin\", function (event) {
    if (event.target.matches(\"textarea, input, select\")) {
      var cell = event.target.closest(\".notebook-cell\");
      if (cell) {
        selectCell(cell, false);
      }
      setMode(\"edit\");
    }
  });

  document.addEventListener(\"submit\", submitPostForm);

  document.addEventListener(\"keydown\", function (event) {
    var target = event.target;
    var editable = target && target.matches && target.matches(\"textarea, input, select\");

    if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === \"s\") {
      event.preventDefault();
      saveNotebook();
      return;
    }

    if (editable) {
      if (event.key === \"Escape\") {
        event.preventDefault();
        target.blur();
        setMode(\"command\");
        return;
      }
      if (event.key === \"Enter\" && event.shiftKey && target.matches(\"textarea\")) {
        event.preventDefault();
        if (!clickCellAction(\"run\")) {
          clickCellAction(\"save\");
        }
      }
      return;
    }

    if (!selectedCell) {
      selectCell(allCells()[0], false);
    }

    var key = event.key.toLowerCase();
    if (event.key === \"Enter\" && event.shiftKey) {
      event.preventDefault();
      clickCellAction(\"run\") || clickCellAction(\"save\");
    } else if (event.key === \"Enter\") {
      event.preventDefault();
      focusEditor();
    } else if (event.key === \"ArrowDown\" || key === \"j\") {
      event.preventDefault();
      moveSelection(1);
    } else if (event.key === \"ArrowUp\" || key === \"k\") {
      event.preventDefault();
      moveSelection(-1);
    } else if (key === \"s\") {
      event.preventDefault();
      saveNotebook();
    } else if (key === \"a\") {
      event.preventDefault();
      clickCellAction(\"insert-above\");
    } else if (key === \"b\") {
      event.preventDefault();
      clickCellAction(\"add-below\");
    } else if (key === \"x\") {
      event.preventDefault();
      clickCellAction(\"cut\");
    } else if (key === \"c\") {
      event.preventDefault();
      clickCellAction(\"copy\");
    } else if (key === \"v\") {
      event.preventDefault();
      clickCellAction(\"paste-below\");
    } else if (key === \"o\") {
      event.preventDefault();
      clickCellAction(\"toggle-output\");
    } else if (key === \"y\") {
      event.preventDefault();
      setCellType(\"code\");
    } else if (key === \"m\") {
      event.preventDefault();
      setCellType(\"markdown\");
    } else if (key === \"r\") {
      event.preventDefault();
      setCellType(\"raw\");
    } else if (key === \"1\") {
      event.preventDefault();
      setCellType(\"section\");
    } else if (key === \"d\") {
      var now = Date.now();
      event.preventDefault();
      if (now - lastD < 650) {
        clickCellAction(\"delete\");
      }
      lastD = now;
    }
  });

  document.addEventListener(\"DOMContentLoaded\", function () {
    wireFilePickers();
    checkServer();
    window.setInterval(checkServer, 5000);
    selectCell(allCells()[0], false);
    setMode(\"command\");
  });
})();
</script>"
          (js-string (text :command-mode language))
          (js-string (text :edit-mode language))
          (js-string (text :selected-cell language))
          (js-string (text :server-online language))
          (js-string (text :server-offline language))
          (js-string (text :sending language))))

(defun render-notebook-page (notebook &key message open-notebooks current-notebook-id
                                      sandbox-enabled-p auth-required-p search-query)
  (let ((language (notebook-language notebook)))
    (with-output-to-string (out)
      (write-string "<!doctype html><html lang=\"" out)
      (write-string (if (eq language :pt-br) "pt-BR" "en") out)
      (write-string "\"><head><meta charset=\"utf-8\">" out)
      (write-string "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">" out)
      (format out "<title>~A</title>" (html-escape (notebook-title notebook)))
      (write-string "<link rel=\"stylesheet\" href=\"/style.css\"></head><body data-mode=\"command\">" out)
      (write-string (render-notebook-header notebook
                                            language
                                            :open-notebooks open-notebooks
                                            :current-notebook-id current-notebook-id)
                    out)
      (write-string "<main class=\"notebook-main\">" out)
      (let ((rendered-message (render-message message)))
        (when rendered-message
          (write-string rendered-message out)))
      (format out "<aside class=\"notice\">~A</aside>"
              (html-escape (text :unsafe-note language)))
      (write-string (render-format-panel notebook
                                         language
                                         :sandbox-enabled-p sandbox-enabled-p
                                         :auth-required-p auth-required-p)
                    out)
      (write-string (render-status-strip notebook language) out)
      (write-string (render-paper-panel notebook language) out)
      (write-string (render-files-panel language) out)
      (write-string "<div class=\"notebook-workspace\">" out)
      (write-string (render-side-panels notebook language search-query) out)
      (format out "<section id=\"cells\" class=\"cells\" aria-label=\"~A\">"
              (html-escape (text :notebook-area language)))
      (dolist (cell (notebook-cells notebook))
        (write-string (render-cell cell language) out))
      (write-string "</section>" out)
      (write-string "</div>" out)
      (write-string "</main>" out)
      (write-string (render-client-script language) out)
      (write-string "</body></html>" out))))

(defun render-stylesheet ()
  "Return the application stylesheet. It is served from Lisp, not from a static asset."
  "html {
  color-scheme: light;
  font-family: -apple-system, BlinkMacSystemFont, \"Segoe UI\", sans-serif;
  background: #ffffff;
  color: #222222;
}

* {
  box-sizing: border-box;
}

body {
  margin: 0;
  background: #ffffff;
}

.notebook-header {
  position: sticky;
  top: 0;
  z-index: 10;
  background: #ffffff;
  border-bottom: 1px solid #cfcfcf;
  box-shadow: 0 1px 2px rgba(0, 0, 0, 0.08);
}

.brand-row {
  min-height: 40px;
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 5px 14px;
  border-bottom: 1px solid #dddddd;
  background: #ffffff;
}

.brand-mark {
  font-size: 20px;
  font-weight: 600;
  color: #f37626;
}

.kernel-state {
  display: flex;
  gap: 12px;
  color: #555555;
  font-size: 12px;
}

.menu-bar {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  min-height: 31px;
  align-items: center;
  padding: 0 12px;
  border-bottom: 1px solid #dddddd;
  background: #f5f5f5;
  color: #333333;
  font-size: 13px;
}

.menu-item {
  position: relative;
}

.menu-item summary {
  list-style: none;
  cursor: pointer;
  padding: 6px 11px;
  border: 1px solid transparent;
  border-radius: 0;
}

.menu-item summary::-webkit-details-marker {
  display: none;
}

.menu-item[open] summary,
.menu-item summary:hover {
  background: #ffffff;
  border-color: #cfcfcf;
  border-bottom-color: #ffffff;
}

.menu-panel {
  position: absolute;
  left: 0;
  top: calc(100% + 1px);
  min-width: 190px;
  z-index: 30;
  border: 1px solid #bdbdbd;
  background: #ffffff;
  box-shadow: 0 3px 8px rgba(0, 0, 0, 0.16);
  padding: 4px 0;
}

.menu-action,
.menu-link {
  width: 100%;
  min-height: 28px;
  display: flex;
  justify-content: flex-start;
  align-items: center;
  border: 0;
  border-radius: 0;
  background: #ffffff;
  color: #222222;
  padding: 5px 14px;
  font: inherit;
  font-size: 13px;
  text-decoration: none;
}

.menu-action:hover,
.menu-link:hover {
  background: #e8f2ff;
}

.notebook-tabs {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
  padding: 7px 14px 0;
  background: #ffffff;
}

.notebook-tab-form {
  margin: 0;
}

.notebook-tab {
  min-height: 28px;
  border-bottom-color: transparent;
  border-radius: 2px 2px 0 0;
  background: #ececec;
}

.notebook-tab.active {
  background: #ffffff;
  border-color: #b8b8b8;
  border-bottom-color: #ffffff;
  font-weight: 600;
}

.title-row {
  display: flex;
  align-items: baseline;
  gap: 12px;
  padding: 9px 14px 7px;
  border-bottom: 1px solid #e2e2e2;
  background: #ffffff;
}

.title-row h1 {
  margin: 0;
  font-size: 22px;
  font-weight: 400;
  letter-spacing: 0;
}

.title-row span {
  color: #6b6b6b;
  font-size: 13px;
}

.notebook-toolbar {
  display: flex;
  flex-wrap: wrap;
  gap: 0;
  align-items: center;
  padding: 6px 12px;
  background: #eeeeee;
  border-bottom: 1px solid #d8d8d8;
}

.toolbar-section,
.toolbar-form,
.path-toolbar {
  display: flex;
  flex-wrap: wrap;
  gap: 5px;
  align-items: center;
}

.toolbar-section {
  min-height: 32px;
  padding: 0 8px;
  border-right: 1px solid #d0d0d0;
}

.toolbar-section:first-child {
  padding-left: 0;
}

.toolbar-section:last-child {
  border-right: 0;
}

.toolbar-form {
  margin: 0;
}

.path-toolbar input,
.toolbar-section input {
  width: min(360px, 100%);
}

.quicklisp-toolbar input {
  width: 150px;
}

.current-path {
  max-width: min(440px, 100%);
  min-height: 30px;
  display: inline-flex;
  align-items: center;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  border: 1px solid #c8c8c8;
  border-radius: 2px;
  padding: 4px 8px;
  background: #ffffff;
  color: #4f5963;
  font-size: 12px;
}

.status-badge {
  min-height: 30px;
  display: inline-flex;
  align-items: center;
  border: 1px solid #c8c8c8;
  border-radius: 2px;
  padding: 4px 8px;
  background: #ffffff;
  color: #444444;
  font-size: 12px;
}

.status-loaded {
  border-color: #80bd80;
  color: #236423;
}

.status-installed {
  border-color: #c9a44f;
  color: #6b4c00;
}

.status-missing,
.status-error {
  border-color: #d09090;
  color: #8b2525;
}

.notebook-main {
  max-width: none;
  margin: 0;
  padding: 12px 24px 72px 14px;
}

.notice,
.message,
.format-strip,
.notebook-details {
  border: 1px solid #d7d7d7;
  background: #ffffff;
  border-radius: 2px;
}

.notice {
  padding: 9px 12px;
  background: #fcf8e3;
  color: #66512c;
}

.message {
  padding: 9px 12px;
  margin-bottom: 10px;
  background: #eef8ee;
  color: #245624;
}

.format-strip {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: 10px;
  padding: 8px 12px;
  color: #555555;
  font-size: 13px;
}

.format-strip strong {
  color: #222222;
}

.notebook-status-strip {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  align-items: center;
  border: 1px solid #d7d7d7;
  border-top: 0;
  border-radius: 0 0 2px 2px;
  background: #f8f8f8;
  padding: 7px 12px;
  color: #555555;
  font-size: 12px;
}

.mode-badge {
  min-width: 86px;
  display: inline-flex;
  justify-content: center;
  border-radius: 2px;
  background: #4a7ebb;
  color: #ffffff;
  padding: 3px 8px;
  font-weight: 600;
}

body[data-mode=\"edit\"] .mode-badge {
  background: #3f8f46;
}

.server-status {
  min-width: 96px;
  display: inline-flex;
  justify-content: center;
  border: 1px solid #c8c8c8;
  border-radius: 2px;
  padding: 3px 8px;
  font-weight: 600;
}

.server-online {
  border-color: #80bd80;
  color: #236423;
}

.server-offline {
  border-color: #d09090;
  color: #8b2525;
}

.notebook-details {
  margin-top: 10px;
}

.notebook-workspace {
  display: grid;
  grid-template-columns: minmax(210px, 280px) minmax(0, 1fr);
  gap: 18px;
  align-items: start;
  margin-top: 14px;
}

.notebook-sidecar {
  position: sticky;
  top: 178px;
  display: grid;
  gap: 10px;
  max-height: calc(100vh - 196px);
  overflow: auto;
}

.side-panel {
  border: 1px solid #d7d7d7;
  border-radius: 2px;
  background: #ffffff;
}

.side-panel h2 {
  margin: 0;
  padding: 8px 10px;
  border-bottom: 1px solid #d7d7d7;
  background: #f5f5f5;
  font-size: 13px;
  font-weight: 600;
  letter-spacing: 0;
}

.toc-list,
.search-results {
  margin: 0;
  padding: 8px 10px 10px 28px;
  font-size: 13px;
}

.toc-list li,
.search-results li {
  margin: 5px 0;
}

.toc-list a,
.search-results a {
  color: #1f5f99;
  text-decoration: none;
}

.toc-list a:hover,
.search-results a:hover {
  text-decoration: underline;
}

.toc-level-2 {
  margin-left: 8px;
}

.toc-level-3,
.toc-level-4,
.toc-level-5,
.toc-level-6 {
  margin-left: 16px;
}

.search-form {
  display: grid;
  gap: 6px;
  padding: 10px;
}

.match-count,
.empty-panel {
  margin: 0;
  padding: 0 10px 10px;
  color: #606060;
  font-size: 13px;
}

.search-results span {
  display: block;
  margin-top: 2px;
  color: #5a6470;
}

.stats-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 1px;
  background: #e6e6e6;
}

.stat-item {
  display: grid;
  gap: 3px;
  min-width: 0;
  padding: 8px 10px;
  background: #ffffff;
}

.stat-item span {
  color: #5d6872;
  font-size: 11px;
  font-weight: 600;
}

.stat-item strong {
  color: #222222;
  font-size: 18px;
  font-weight: 500;
}

.notebook-details summary {
  cursor: pointer;
  padding: 9px 12px;
  background: #f5f5f5;
  border-bottom: 1px solid #d7d7d7;
  font-weight: 600;
}

.paper-form,
.file-form {
  display: grid;
  grid-template-columns: minmax(220px, 1fr) minmax(220px, 1fr) minmax(150px, 220px) auto;
  gap: 12px;
  align-items: end;
  padding: 12px;
}

.wide-field {
  grid-column: 1 / -1;
}

form {
  margin: 0;
}

label {
  display: grid;
  gap: 5px;
  color: #555555;
  font-size: 12px;
  font-weight: 600;
}

input,
select,
textarea {
  width: 100%;
  border: 1px solid #bdbdbd;
  border-radius: 2px;
  background: #ffffff;
  color: #222222;
  font: inherit;
}

input,
select {
  min-height: 30px;
  padding: 4px 8px;
}

textarea {
  min-height: 132px;
  resize: vertical;
  padding: 8px;
  font-family: \"SFMono-Regular\", Consolas, \"Liberation Mono\", monospace;
  font-size: 14px;
  line-height: 1.5;
}

button,
.button {
  min-height: 30px;
  border: 1px solid #b8b8b8;
  border-radius: 2px;
  background: linear-gradient(#ffffff, #e6e6e6);
  color: #222222;
  padding: 4px 10px;
  font: inherit;
  font-size: 13px;
  cursor: pointer;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  text-decoration: none;
}

button:hover,
.button:hover {
  background: linear-gradient(#ffffff, #dcdcdc);
}

button.primary,
.button.primary {
  border-color: #2f7d32;
  background: linear-gradient(#5fb760, #3f9d40);
  color: #ffffff;
}

button.danger {
  color: #9b2222;
}

.cells {
  margin-top: 18px;
}

.notebook-cell {
  border: 1px solid transparent;
  border-left: 5px solid transparent;
  margin: 7px 0 10px;
  padding: 5px 0;
}

.notebook-cell:hover,
.notebook-cell:focus-within {
  border-color: transparent;
  border-left-color: #42a5f5;
}

.notebook-cell.selected-cell {
  border-color: #d6e6f5;
  border-left-color: #42a5f5;
  background: #fbfdff;
}

.notebook-cell.selected-cell .input-area {
  border-color: #42a5f5;
}

body[data-mode=\"edit\"] .notebook-cell.selected-cell {
  border-left-color: #3f8f46;
}

body[data-mode=\"edit\"] .notebook-cell.selected-cell .input-area {
  border-color: #3f8f46;
}

.status-idle {
  border-left-color: transparent;
}

.status-ok {
  border-left-color: #4caf50;
}

.status-error {
  border-left-color: #d9534f;
}

.cell-form,
.cell-result {
  display: grid;
  grid-template-columns: 86px minmax(0, 1fr);
  gap: 10px;
  align-items: start;
}

.cell-prompt {
  padding-top: 42px;
  text-align: right;
  font-family: \"SFMono-Regular\", Consolas, \"Liberation Mono\", monospace;
  color: #2f6f9f;
  font-size: 13px;
  user-select: none;
}

.cell-result .cell-prompt {
  padding-top: 9px;
}

.muted-prompt {
  color: #777777;
}

.output-prompt {
  color: #9b5500;
}

.cell-body,
.result-body {
  min-width: 0;
}

.cell-toolbar-inline {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 7px;
  min-height: 34px;
  align-items: center;
  padding: 0 0 5px;
}

.cell-type-picker {
  grid-template-columns: auto minmax(150px, 220px);
  align-items: center;
  margin-right: auto;
}

.cell-tags {
  grid-template-columns: auto minmax(140px, 220px);
  align-items: center;
}

.cell-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 5px;
}

.input-area {
  border: 1px solid #cfcfcf;
  background: #f7f7f7;
}

.input-area textarea {
  min-height: 112px;
  border: 0;
  background: #f7f7f7;
  outline: none;
}

.cell-output,
.cell-error,
.markdown-preview,
.raw-preview {
  margin: 0;
  padding: 10px;
  overflow: auto;
}

.cell-output {
  background: #ffffff;
  color: #222222;
  border: 1px solid #d7d7d7;
  white-space: pre-wrap;
}

.cell-output.muted {
  color: #777777;
}

.cell-error {
  margin-top: 6px;
  background: #fff1f1;
  color: #8b2525;
  border: 1px solid #d9534f;
  white-space: pre-wrap;
}

.markdown-preview {
  border: 1px solid transparent;
  background: #ffffff;
  font-family: Georgia, \"Times New Roman\", serif;
  line-height: 1.55;
}

.markdown-preview h2,
.markdown-preview h3,
.markdown-preview h4,
.markdown-preview h5,
.markdown-preview h6,
.markdown-preview p {
  margin: 0 0 10px;
}

.markdown-preview p:last-child,
.markdown-preview h2:last-child,
.markdown-preview h3:last-child,
.markdown-preview h4:last-child,
.markdown-preview h5:last-child,
.markdown-preview h6:last-child {
  margin-bottom: 0;
}

.markdown-preview ul,
.markdown-preview ol {
  margin: 8px 0 8px 22px;
  padding: 0;
}

.markdown-preview blockquote {
  margin: 10px 0;
  padding-left: 12px;
  border-left: 4px solid #d0d7de;
  color: #4d5966;
}

.markdown-preview code {
  padding: 1px 4px;
  background: #eef2f6;
  border-radius: 2px;
}

.markdown-preview pre code {
  display: block;
  padding: 10px;
  overflow: auto;
  background: #f4f6f8;
}

.raw-preview {
  border: 1px solid #d7d7d7;
  background: #fbfbfb;
  color: #333333;
  white-space: pre-wrap;
}

.markdown-preview img,
.image-output img {
  max-width: 100%;
  height: auto;
}

.image-output {
  margin: 0;
}

.image-output figcaption {
  margin-top: 6px;
  color: #5a6470;
  font-size: 13px;
}

.plot-output {
  max-width: 760px;
}

.plot-svg {
  width: 100%;
  height: auto;
}

.plot-svg rect {
  fill: #ffffff;
  stroke: #d5dce4;
}

.plot-axis {
  stroke: #5b6675;
}

.plot-line {
  fill: none;
  stroke: #1f77b4;
  stroke-width: 3;
}

.plot-point {
  fill: #1f77b4;
}

.plot-label {
  fill: #4b5866;
  font: 12px Arial, sans-serif;
}

.empty-media {
  border: 1px dashed #c8c8c8;
  color: #666666;
  padding: 10px;
  background: #fafafa;
}

.doc-page {
  max-width: 1120px;
  margin: 0 auto;
  padding: 24px;
  display: grid;
  grid-template-columns: minmax(180px, 240px) minmax(0, 1fr);
  gap: 24px;
}

.doc-nav {
  position: sticky;
  top: 16px;
  align-self: start;
  display: grid;
  gap: 2px;
  border: 1px solid #d7d7d7;
  background: #ffffff;
  padding: 6px;
}

.doc-nav a {
  min-height: 30px;
  display: flex;
  align-items: center;
  border-radius: 2px;
  color: #1f5f99;
  padding: 5px 8px;
  font-size: 13px;
  text-decoration: none;
}

.doc-nav a:hover,
.doc-nav a.active {
  background: #e8f2ff;
}

.doc-nav a.active {
  color: #222222;
  font-weight: 600;
}

.doc-article {
  min-width: 0;
  line-height: 1.6;
}

.doc-article h1,
.doc-article h2,
.doc-article h3 {
  letter-spacing: 0;
}

.doc-article pre {
  overflow: auto;
  border: 1px solid #d7d7d7;
  background: #f7f7f7;
  padding: 12px;
}

@media (max-width: 760px) {
  .paper-form,
  .file-form {
    grid-template-columns: 1fr;
  }

  .notebook-workspace {
    grid-template-columns: 1fr;
  }

  .notebook-sidecar {
    position: static;
    max-height: none;
  }

  .doc-page {
    grid-template-columns: 1fr;
    padding: 14px;
  }

  .doc-nav {
    position: static;
  }

  .cell-form,
  .cell-result {
    grid-template-columns: 1fr;
  }

  .cell-prompt {
    padding-top: 0;
    text-align: left;
  }

  .cell-type-picker {
    grid-template-columns: 1fr;
  }

  .cell-tags {
    grid-template-columns: 1fr;
  }

  .path-toolbar,
  .toolbar-section,
  .notebook-toolbar {
    align-items: stretch;
  }

  button,
  .button {
    width: auto;
  }
}
")
