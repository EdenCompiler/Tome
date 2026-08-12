(require :asdf)

(defparameter *test-root*
  (make-pathname :name nil :type nil :defaults *load-truename*))

(defparameter *project-root*
  (merge-pathnames "../" *test-root*))

(asdf:load-asd (merge-pathnames "tome.asd" *project-root*))
(asdf:load-system :tome)

(defvar *failures* 0)

(defparameter *documentation-files*
  '("README.md"
    "getting-started.md"
    "core-concepts.md"
    "page-format.md"
    "modules-reference.md"
    "tools-reference.md"
    "examples-guide.md"))

(defun check (name condition)
  (format t "~A: ~A~%" (if condition "PASS" "FAIL") name)
  (unless condition
    (incf *failures*)))

(defun check-equal (name expected actual)
  (check name (equal expected actual))
  (unless (equal expected actual)
    (format t "  expected: ~S~%  actual:   ~S~%" expected actual)))

(defun run-tests ()
  (check-equal "normalizes Brazilian Portuguese"
               :pt-br
               (tome.i18n:normalize-language "pt_BR"))
  (check-equal "renders pt-br translation"
               "Configurações"
               (tome.i18n:text :settings :pt-br))
  (check "reports optional Quicklisp status"
         (member (tome.quicklisp:quicklisp-status)
                 '(:loaded :installed :missing :error)))
  (check-equal "normalizes paper section cells"
               :section
               (tome.notebook:normalize-cell-type "section"))
  (check-equal "normalizes image cells"
               :image
               (tome.notebook:normalize-cell-type "image"))
  (check-equal "normalizes plot cells"
               :plot
               (tome.notebook:normalize-cell-type "plot"))
  (check-equal "normalizes raw cells"
               :raw
               (tome.notebook:normalize-cell-type "raw"))
  (check "resolves localhost for HTTP binding"
         (equalp #(127 0 0 1) (tome.http::ipv4-address "localhost")))
  (check "uses pages folder by default"
         (search "pages/untitled.page"
                 (namestring tome.notebook:*default-notebook-file*)))
  (check "has English documentation hub"
         (probe-file (merge-pathnames "doc-en/README.md" *project-root*)))
  (check "has Portuguese documentation hub"
         (probe-file (merge-pathnames "doc-ptbr/README.md" *project-root*)))
  (dolist (file *documentation-files*)
    (check (format nil "has English documentation file ~A" file)
           (probe-file (merge-pathnames (format nil "doc-en/~A" file)
                                        *project-root*)))
    (check (format nil "has Portuguese documentation file ~A" file)
           (probe-file (merge-pathnames (format nil "doc-ptbr/~A" file)
                                        *project-root*))))
  (let* ((docs-response
           (tome.server::route
            (tome.http::make-request :method "GET"
                                     :path "/docs/en"
                                     :query nil
                                     :params nil
                                     :headers nil
                                     :body "")))
         (docs-body (tome.http::http-response-body docs-response)))
    (check-equal "serves English documentation route"
                 200
                 (tome.http::http-response-status docs-response))
    (check "renders documentation navigation"
           (search "doc-nav" docs-body))
    (check "renders documentation article"
           (search "doc-article" docs-body)))
  (let ((health-response
          (tome.server::route
           (tome.http::make-request :method "GET"
                                    :path "/health"
                                    :query nil
                                    :params nil
                                    :headers nil
                                    :body ""))))
    (check-equal "serves health route"
                 200
                 (tome.http::http-response-status health-response))
    (check-equal "health route returns ok"
                 "ok"
                 (tome.http::http-response-body health-response)))
  (let* ((tome.server:*auth-token* "secret")
         (docs-response
           (tome.server::route
            (tome.http::make-request :method "GET"
                                     :path "/docs/en"
                                     :query nil
                                     :params nil
                                     :headers nil
                                     :body "")))
         (docs-body (tome.http::http-response-body docs-response)))
    (check "protects documentation route when auth is enabled"
           (search "Tome login" docs-body)))
  (let* ((english-example-pages
           (directory (merge-pathnames "pages/examples/en/*.page"
                                       *project-root*)))
         (portuguese-example-pages
           (directory (merge-pathnames "pages/examples/pt-br/*.page"
                                       *project-root*)))
         (example-pages (append english-example-pages portuguese-example-pages)))
    (check "ships English example scientific pages"
           (>= (length english-example-pages) 8))
    (check "ships Portuguese example scientific pages"
           (>= (length portuguese-example-pages) 5))
    (dolist (path english-example-pages)
      (check-equal (format nil "English example uses English language ~A"
                           (file-namestring path))
                   :en
                   (tome.notebook:notebook-language
                    (tome.notebook:load-notebook path))))
    (dolist (path portuguese-example-pages)
      (check-equal (format nil "Portuguese example uses pt-br language ~A"
                           (file-namestring path))
                   :pt-br
                   (tome.notebook:notebook-language
                    (tome.notebook:load-notebook path))))
    (dolist (path example-pages)
      (let* ((notebook (tome.notebook:load-notebook path))
             (html (tome.export:export-notebook-as-html notebook))
             (markdown (tome.export:export-notebook-as-markdown notebook)))
        (check (format nil "loads example page ~A" (file-namestring path))
               (tome.notebook:notebook-cells notebook))
        (check (format nil "exports example page ~A to html"
                       (file-namestring path))
               (search "<article>" html))
        (check (format nil "exports example page ~A to markdown"
                       (file-namestring path))
               (> (length markdown) 100))
        (tome.evaluator:reset-evaluator)
        (dotimes (pass 2)
          (dolist (cell (tome.notebook:notebook-cells notebook))
            (when (eq (tome.notebook:cell-type cell) :code)
              (tome.evaluator:evaluate-cell cell)
              (check-equal (format nil "runs example code cell ~A/~D pass ~D"
                                   (file-namestring path)
                                   (tome.notebook:cell-id cell)
                                   (1+ pass))
                           :ok
                           (tome.notebook:cell-status cell))
              (check-equal (format nil "runs example code cell ~A/~D pass ~D without warnings"
                                   (file-namestring path)
                                   (tome.notebook:cell-id cell)
                                   (1+ pass))
                           nil
                           (tome.notebook:cell-error-message cell))))))))
  (check-equal "adds page extension to extensionless paths"
               "report.page"
               (file-namestring (tome.dialogs:ensure-page-extension "report")))
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "(+ 40 2)")
    (check-equal "evaluates Common Lisp status" :ok status)
    (check "evaluates Common Lisp value" (search "42" output))
    (check-equal "evaluates Common Lisp without error output" nil error))
  (let* ((notebook (tome.notebook:make-notebook :language :pt-br))
         (first-cell (first (tome.notebook:notebook-cells notebook)))
         (second-cell (tome.notebook:add-cell notebook
                                             :type :markdown
                                             :content "# Olá")))
    (tome.notebook:move-cell notebook (tome.notebook:cell-id second-cell) :up)
    (tome.notebook:move-cell notebook (tome.notebook:cell-id second-cell) :up)
    (check-equal "moves cells"
                 (tome.notebook:cell-id second-cell)
                 (tome.notebook:cell-id (first (tome.notebook:notebook-cells notebook))))
    (tome.notebook:update-cell first-cell :content "(defparameter *answer* 42)")
    (check-equal "updates cell content"
                 "(defparameter *answer* 42)"
                 (tome.notebook:cell-content first-cell))
    (tome.notebook:update-cell first-cell :tags "draft, figure, draft")
    (check-equal "updates cell tags"
                 '("draft" "figure")
                 (tome.notebook:cell-tags first-cell))
    (let ((html (tome.render:render-notebook-page notebook :search-query "Olá")))
      (check "renders localized page" (search "Artigo" html))
      (check "renders localized code label" (search "Código" html))
      (check "renders bibliography cell type" (search "Bibliografia" html))
      (check "renders raw cell type" (search "Adicionar raw" html))
      (check "renders markdown preview" (search "markdown-preview" html))
      (check "renders optional Quicklisp controls" (search "/quicklisp/load" html))
      (check "renders file menu actions" (search "/notebook/new" html))
      (check "renders checkpoint actions" (search "/notebook/checkpoint/save" html))
      (check "renders insert menu actions" (search "menu-panel" html))
      (check "renders paste menu action" (search "/cell/paste" html))
      (check "renders kernel menu actions" (search "/kernel/restart" html))
      (check "renders view menu anchors" (search "#paper-panel" html))
      (check "renders table of contents panel" (search "toc-panel" html))
      (check "renders search panel" (search "search-panel" html))
      (check "renders statistics panel" (search "statistics-panel" html))
      (check "renders cell tags editor" (search "name=\"tags\"" html))
      (check "renders search results" (search "resultados" html))
      (check "renders output visibility actions" (search "/notebook/hide-outputs" html))
      (check "renders export controls" (search "/export/html" html))
      (check "renders latex export controls" (search "/export/latex" html))
      (check "renders file upload panel" (search "/files/upload" html))
      (check "renders file picker upload control" (search "data-upload-picker" html))
      (check "renders file download panel" (search "/files/download" html))
      (check "renders save-as dialog action" (search "/notebook/save-as" html))
      (check "renders open dialog action" (search "/notebook/open" html))
      (check "renders Jupyter-like toolbar groups" (search "toolbar-section" html))
      (check "renders Jupyter-like cell toolbar" (search "cell-toolbar-inline" html))
      (check "renders Jupyter-like input area" (search "input-area" html))
      (check "renders edit menu" (search "Editar" html))
      (check "renders page extension" (search ".page" html))
      (check "renders help menu" (search "Ajuda" html))
      (check "renders local docs links" (search "/docs/pt-br" html))
      (check "renders command mode status" (search "mode-badge" html))
      (check "renders server status" (search "server-status" html))
      (check "renders selected cell label" (search "selected-cell-label" html))
      (check "renders keyboard client script" (search "function allCells" html))
      (check "renders async form submit script" (search "function submitPostForm" html))
      (check "renders selectable cell data" (search "data-cell-id" html))
      (check "renders notebook area label" (search "aria-label=\"Notebook\"" html))
      (check "renders page tab action" (search "/notebooks/new" html))))
  (let ((stylesheet (tome.render:render-stylesheet)))
    (check "styles selected cells" (search ".notebook-cell.selected-cell" stylesheet))
    (check "styles notebook status strip" (search ".notebook-status-strip" stylesheet))
    (check "styles server offline status" (search ".server-offline" stylesheet))
    (check "styles documentation pages" (search ".doc-page" stylesheet)))
  (let ((notebook (tome.notebook:make-notebook)))
    (tome.notebook:add-cell notebook
                            :type :raw
                            :content "Plain appendix text"
                            :tags '("appendix" "draft"))
    (tome.notebook:add-cell notebook
                            :type :markdown
                            :content "# Methods

Write notes here.")
    (let ((statistics (tome.analysis:notebook-statistics notebook))
          (headings (tome.analysis:notebook-headings notebook))
          (matches (tome.analysis:search-notebook notebook "appendix")))
      (check-equal "counts raw cells"
                   1
                   (getf statistics :raw-cells))
      (check "counts page words" (> (getf statistics :word-count) 0))
      (check-equal "extracts notebook headings"
                   "Introduction"
                   (getf (first headings) :title))
      (check "searches cell tags" matches)))
  (let ((html (tome.markdown:markdown-to-html "# Title

- one
- two

> quoted

See [Tome](https://example.com) and `code`.")))
    (check "renders markdown lists" (search "<ul>" html))
    (check "renders markdown blockquotes" (search "<blockquote>" html))
    (check "renders markdown links" (search "<a href=\"https://example.com\"" html))
    (check "renders markdown code spans" (search "<code>code</code>" html)))
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "(defparameter *reset-probe* 12)")
    (declare (ignore output error))
    (check-equal "defines evaluator state" :ok status))
  (tome.evaluator:reset-evaluator)
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "*reset-probe*")
    (declare (ignore output))
    (check-equal "kernel restart clears evaluator state" :error status)
    (check "kernel restart reports missing state" error))
  (let ((notebook (tome.notebook:make-notebook)))
    (check-equal "ignores invalid cell lookup" nil (tome.notebook:find-cell notebook "bad-id"))
    (tome.notebook:delete-cell notebook "bad-id")
    (check "keeps cells after invalid delete" (tome.notebook:notebook-cells notebook)))
  (let* ((path #P"/tmp/tome-test-page.page")
         (notebook (tome.notebook:make-notebook :title "Saved Tome"
                                                :authors "Ada Lovelace"
                                                :abstract "A programmable paper."
                                                :keywords "lisp, notebook"
                                                :language :en)))
    (unwind-protect
         (progn
           (tome.notebook:add-cell notebook
                                   :type :raw
                                   :content "Plain raw appendix"
                                   :tags '("appendix" "draft"))
           (tome.notebook:save-notebook notebook path)
           (with-open-file (stream path :direction :input :external-format :utf-8)
             (let ((*read-eval* nil))
               (let ((form (read stream)))
                 (check-equal "writes Page tag" :page (first form))
                 (check-equal "writes Tome format version"
                              tome.notebook:*tome-format-version*
                              (getf (rest form) :format-version)))))
           (let ((loaded (tome.notebook:load-notebook path)))
             (check-equal "loads saved title"
                          "Saved Tome"
                          (tome.notebook:notebook-title loaded))
             (check-equal "loads saved authors"
                          "Ada Lovelace"
                          (tome.notebook:notebook-authors loaded))
             (check-equal "loads saved language"
                          :en
                          (tome.notebook:notebook-language loaded))
             (let ((raw-cell (find :raw
                                   (tome.notebook:notebook-cells loaded)
                                   :key #'tome.notebook:cell-type)))
               (check "loads raw cell" raw-cell)
               (check-equal "loads cell tags"
                            '("appendix" "draft")
                            (tome.notebook:cell-tags raw-cell)))
             (let ((markdown (tome.export:export-notebook-as-markdown loaded))
                   (html (tome.export:export-notebook-as-html loaded))
                   (latex (tome.export:export-notebook-as-latex loaded))
                   (pdf (tome.export:export-notebook-as-pdf loaded)))
               (check "exports paper metadata to markdown" (search "Ada Lovelace" markdown))
               (check "exports raw cells to markdown" (search "Plain raw appendix" markdown))
               (check "exports code cells to markdown" (search "```lisp" markdown))
               (check "exports standalone html" (search "<article>" html))
               (check "exports raw cells to html" (search "raw-cell" html))
               (check "exports latex document" (search "\\documentclass" latex))
               (check "exports raw cells to latex" (search "Plain raw appendix" latex))
               (check "exports pdf document" (search "%PDF" pdf)))))
      (when (probe-file path)
        (delete-file path))))
  (let ((path #P"/tmp/tome-legacy-pages.pages"))
    (unwind-protect
         (progn
           (with-open-file (stream path
                                   :direction :output
                                   :if-exists :supersede
                                   :if-does-not-exist :create
                                   :external-format :utf-8)
             (write '(:pages
                      :format-version 3
                      :metadata (:title "Legacy Pages" :language :en)
                      :next-cell-id 2
                      :cells ((:id 1 :type :code :content "(+ 3 3)")))
                    :stream stream))
           (let ((loaded (tome.notebook:load-notebook path)))
             (check-equal "loads legacy pages title"
                          "Legacy Pages"
                          (tome.notebook:notebook-title loaded))))
      (when (probe-file path)
        (delete-file path))))
  (let* ((notebook (tome.notebook:make-notebook))
         (cell (find :code (tome.notebook:notebook-cells notebook)
                     :key #'tome.notebook:cell-type)))
    (tome.evaluator:evaluate-cell cell
                                  :execution-count
                                  (tome.notebook:next-execution-count notebook))
    (check-equal "stores execution count"
                 1
                 (tome.notebook:cell-execution-count cell))
    (check "stores execution output" (search "3" (tome.notebook:cell-output cell)))
    (tome.notebook:duplicate-cell notebook (tome.notebook:cell-id cell))
    (check-equal "duplicates cells"
                 3
                 (length (tome.notebook:notebook-cells notebook)))
    (let ((copy-data (tome.notebook:cell-copy-data cell)))
      (tome.notebook:paste-cell notebook copy-data :before-id (tome.notebook:cell-id cell))
      (check-equal "pastes cells before target"
                   :code
                   (tome.notebook:cell-type (second (tome.notebook:notebook-cells notebook)))))
    (tome.notebook:set-notebook-outputs-hidden notebook t)
    (check-equal "hides notebook outputs"
                 t
                 (tome.notebook:cell-output-hidden-p cell))
    (let ((html (tome.render:render-notebook-page notebook)))
      (check "renders hidden output marker" (search "Output hidden." html)))
    (tome.notebook:set-notebook-outputs-hidden notebook nil)
    (check-equal "shows notebook outputs"
                 nil
                 (tome.notebook:cell-output-hidden-p cell))
    (tome.notebook:clear-notebook-outputs notebook)
    (check-equal "clears execution count"
                 nil
                 (tome.notebook:cell-execution-count cell))
    (check-equal "clears execution output"
                 ""
                 (tome.notebook:cell-output cell)))
  (let ((notebook (tome.notebook:make-notebook)))
    (tome.notebook:add-cell notebook
                            :type :image
                            :content "/files/figure.svg
Example figure")
    (tome.notebook:add-cell notebook
                            :type :plot
                            :content "0,0
1,1
2,4")
    (let ((html (tome.render:render-notebook-page notebook)))
      (check "renders image cells" (search "image-output" html))
      (check "renders plot cells" (search "plot-svg" html)))
    (multiple-value-bind (source caption)
        (tome.media:image-cell-parts "/files/figure.svg
Example figure")
      (check-equal "parses image source for export"
                   "/files/figure.svg"
                   source)
      (check-equal "parses image caption for export"
                   "Example figure"
                   caption))
    (check "exports image captions to markdown"
           (search "![Example figure](/files/figure.svg)"
                   (tome.export:export-notebook-as-markdown notebook))))
  (unwind-protect
       (progn
         (tome.plugins:register-cell-type
          :note
          :label "Note"
          :renderer (lambda (cell language)
                      (declare (ignore language))
                      (format nil "<aside class=\"note-cell\">~A</aside>"
                              (tome.http:html-escape
                               (tome.notebook:cell-content cell)))))
         (let ((notebook (tome.notebook:make-notebook)))
           (tome.notebook:add-cell notebook
                                   :type :note
                                   :content "Plugin content")
           (check-equal "normalizes plugin cells"
                        :note
                        (tome.notebook:normalize-cell-type "note"))
           (check "renders plugin cells"
                  (search "Plugin content"
                          (tome.render:render-notebook-page notebook)))
           (check "exports plugin cells to html"
                  (search "Plugin content"
                          (tome.export:export-notebook-as-html notebook)))
           (check "exports plugin cells to markdown fallback"
                  (search "```note"
                          (tome.export:export-notebook-as-markdown notebook)))
           (check "exports plugin cells to latex fallback"
                  (search "Plugin content"
                          (tome.export:export-notebook-as-latex notebook)))))
    (tome.plugins:unregister-cell-type :note))
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "(open #P\"/tmp/tome-sandbox-probe\")")
    (declare (ignore output))
    (check-equal "sandbox blocks file primitives" :error status)
    (check "sandbox reports blocked code" (search "Sandbox blocked" error)))
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "#'open")
    (declare (ignore output))
    (check-equal "sandbox blocks blocked function designators" :error status)
    (check "sandbox reports blocked function designator" (search "Sandbox blocked" error)))
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "(symbol-function 'open)")
    (declare (ignore output))
    (check-equal "sandbox blocks dynamic function lookup" :error status)
    (check "sandbox reports dynamic function lookup" (search "Sandbox blocked" error)))
  (multiple-value-bind (status output error)
      (tome.evaluator:evaluate-string "(mapcar #'open (list #P\"/tmp/tome-sandbox-probe\"))")
    (declare (ignore output))
    (check-equal "sandbox blocks mapped blocked function" :error status)
    (check "sandbox reports mapped blocked function" (search "Sandbox blocked" error)))
  (let ((path #P"/tmp/tome-legacy-tomebook.tomebook"))
    (unwind-protect
         (progn
           (with-open-file (stream path
                                   :direction :output
                                   :if-exists :supersede
                                   :if-does-not-exist :create
                                   :external-format :utf-8)
             (write '(:tomebook
                      :format-version 2
                      :metadata (:title "Legacy Tomebook" :language :en)
                      :next-cell-id 2
                      :cells ((:id 1 :type :code :content "(+ 2 2)")))
                    :stream stream))
           (let ((loaded (tome.notebook:load-notebook path)))
             (check-equal "loads legacy tomebook title"
                          "Legacy Tomebook"
                          (tome.notebook:notebook-title loaded))))
      (when (probe-file path)
        (delete-file path))))
  (let ((path #P"/tmp/tome-old-format.tome"))
    (unwind-protect
         (progn
           (with-open-file (stream path
                                   :direction :output
                                   :if-exists :supersede
                                   :if-does-not-exist :create
                                   :external-format :utf-8)
             (write '(:version 1
                      :title "Old Tome"
                      :language :en
                      :next-cell-id 2
                      :cells ((:id 1 :type :code :content "(+ 1 1)")))
                    :stream stream))
           (let ((loaded (tome.notebook:load-notebook path)))
             (check-equal "loads old format title"
                          "Old Tome"
                          (tome.notebook:notebook-title loaded))))
      (when (probe-file path)
        (delete-file path))))
  (if (zerop *failures*)
      (format t "All Tome tests passed.~%")
      (progn
        (format t "~D Tome test(s) failed.~%" *failures*)
        (sb-ext:exit :code 1))))

(run-tests)
