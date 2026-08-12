(defpackage #:tome.util
  (:use #:cl)
  (:export
   #:blank-string-p
   #:ensure-list
   #:keywordize
   #:read-file-string
   #:split-string
   #:string-prefix-p
   #:trim
   #:write-file-string))

(defpackage #:tome.i18n
  (:use #:cl)
  (:import-from #:tome.util
                #:keywordize)
  (:export
   #:*default-language*
   #:language-label
   #:normalize-language
   #:register-language
   #:supported-languages
   #:text))

(defpackage #:tome.notebook
  (:use #:cl)
  (:import-from #:tome.i18n
                #:normalize-language)
  (:import-from #:tome.util
                #:blank-string-p
                #:split-string
                #:trim)
  (:export
   #:*cell-types*
   #:*default-notebook-file*
   #:*tome-format-version*
   #:add-cell
   #:cell
   #:cell-content
   #:cell-error-message
   #:cell-execution-count
   #:cell-id
   #:cell-output
   #:cell-output-hidden-p
   #:cell-status
   #:cell-tags
   #:cell-type
   #:clear-cell-output
   #:clear-notebook-outputs
   #:cell-copy-data
   #:delete-cell
   #:duplicate-cell
   #:find-cell
   #:paste-cell
   #:load-notebook
   #:make-notebook
   #:mark-cell-output
   #:move-cell
   #:new-cell-id
   #:next-execution-count
   #:normalize-cell-type
   #:notebook
   #:notebook-abstract
   #:notebook-authors
   #:notebook-cells
   #:notebook-created-at
   #:notebook-execution-count
   #:notebook-format-version
   #:notebook-keywords
   #:notebook-language
   #:notebook-next-cell-id
   #:notebook-path
   #:notebook-title
   #:notebook-updated-at
   #:save-notebook
   #:set-notebook-outputs-hidden
   #:parse-cell-tags
   #:cell-tags->string
   #:update-cell))

(defpackage #:tome.analysis
  (:use #:cl)
  (:import-from #:tome.notebook
                #:cell-content
                #:cell-error-message
                #:cell-id
                #:cell-output
                #:cell-tags
                #:cell-type
                #:notebook-cells)
  (:import-from #:tome.util
                #:blank-string-p
                #:split-string
                #:string-prefix-p
                #:trim)
  (:export
   #:notebook-headings
   #:notebook-statistics
   #:search-notebook))

(defpackage #:tome.quicklisp
  (:use #:cl)
  (:import-from #:tome.util
                #:blank-string-p
                #:trim)
  (:export
   #:*quicklisp-setup-path*
   #:ensure-quicklisp-loaded
   #:quicklisp-loaded-p
   #:quicklisp-setup-path
   #:quicklisp-status
   #:quickload-library))

(defpackage #:tome.evaluator
  (:use #:cl)
  (:import-from #:tome.notebook
                #:cell
                #:cell-content
                #:cell-type
                #:mark-cell-output)
  (:export
   #:*sandbox-enabled*
   #:*evaluation-timeout-seconds*
   #:evaluate-cell
   #:evaluate-string
   #:reset-evaluator))

(defpackage #:tome.http
  (:use #:cl)
  (:export
   #:bad-request-response
   #:css-response
   #:html-escape
   #:html-response
   #:header-value
   #:not-found-response
   #:param
   #:plain-response
   #:query-param
   #:redirect-response
   #:typed-response
   #:request
   #:request-body
   #:request-headers
   #:request-method
   #:request-params
   #:request-path
   #:request-query
   #:start-http-server
   #:stop-http-server
   #:url-decode
   #:url-encode))

(defpackage #:tome.markdown
  (:use #:cl)
  (:import-from #:tome.http
                #:html-escape)
  (:import-from #:tome.util
                #:blank-string-p
                #:split-string
                #:string-prefix-p
                #:trim)
  (:export
   #:markdown-to-html
   #:markdown-to-latex
   #:text-to-latex))

(defpackage #:tome.media
  (:use #:cl)
  (:import-from #:tome.http
                #:html-escape)
  (:import-from #:tome.util
                #:blank-string-p
                #:split-string
                #:string-prefix-p
                #:trim)
  (:export
   #:image-cell-parts
   #:plot-to-svg
   #:render-image-cell
   #:render-plot-cell))

(defpackage #:tome.plugins
  (:use #:cl)
  (:import-from #:tome.notebook
                #:*cell-types*
                #:cell
                #:cell-content
                #:cell-type
                #:normalize-cell-type)
  (:export
   #:cell-type-label
   #:cell-type-renderer
   #:list-cell-types
   #:register-cell-type
   #:render-plugin-cell
   #:unregister-cell-type))

(defpackage #:tome.dialogs
  (:use #:cl)
  (:import-from #:tome.util
                #:blank-string-p
                #:trim)
  (:export
   #:choose-page-path
   #:ensure-page-extension))

(defpackage #:tome.render
  (:use #:cl)
  (:import-from #:tome.analysis
                #:notebook-headings
                #:notebook-statistics
                #:search-notebook)
  (:import-from #:tome.http
                #:html-escape
                #:url-encode)
  (:import-from #:tome.i18n
                #:language-label
                #:supported-languages
                #:text)
  (:import-from #:tome.markdown
                #:markdown-to-html)
  (:import-from #:tome.media
                #:render-image-cell
                #:render-plot-cell)
  (:import-from #:tome.plugins
                #:list-cell-types
                #:render-plugin-cell)
  (:import-from #:tome.notebook
                #:cell-content
                #:cell-error-message
                #:cell-execution-count
                #:cell-id
                #:cell-output
                #:cell-output-hidden-p
                #:cell-status
                #:cell-tags
                #:cell-tags->string
                #:cell-type
                #:notebook-abstract
                #:notebook-authors
                #:notebook-cells
                #:notebook-format-version
                #:notebook-keywords
                #:notebook-language
                #:notebook-path
                #:notebook-title)
  (:import-from #:tome.quicklisp
                #:quicklisp-status)
  (:export
   #:render-notebook-page
   #:render-stylesheet))

(defpackage #:tome.export
  (:use #:cl)
  (:import-from #:tome.http
                #:html-escape)
  (:import-from #:tome.markdown
                #:markdown-to-html
                #:markdown-to-latex
                #:text-to-latex)
  (:import-from #:tome.media
                #:image-cell-parts
                #:render-image-cell
                #:render-plot-cell)
  (:import-from #:tome.plugins
                #:render-plugin-cell)
  (:import-from #:tome.notebook
                #:cell-content
                #:cell-error-message
                #:cell-output
                #:cell-status
                #:cell-type
                #:notebook-abstract
                #:notebook-authors
                #:notebook-cells
                #:notebook-keywords
                #:notebook-language
                #:notebook-title)
  (:export
   #:export-notebook-as-html
   #:export-notebook-as-latex
   #:export-notebook-as-markdown
   #:export-notebook-as-pdf))

(defpackage #:tome.server
  (:use #:cl)
  (:import-from #:tome.evaluator
                #:evaluate-cell
                #:reset-evaluator)
  (:import-from #:tome.dialogs
                #:choose-page-path
                #:ensure-page-extension)
  (:import-from #:tome.http
                #:bad-request-response
                #:css-response
                #:header-value
                #:html-response
                #:not-found-response
                #:param
                #:plain-response
                #:query-param
                #:redirect-response
                #:request-headers
                #:request-method
                #:request-path
                #:start-http-server
                #:stop-http-server
                #:typed-response)
  (:import-from #:tome.i18n
                #:normalize-language
                #:text)
  (:import-from #:tome.export
                #:export-notebook-as-html
                #:export-notebook-as-latex
                #:export-notebook-as-markdown
                #:export-notebook-as-pdf)
  (:import-from #:tome.quicklisp
                #:ensure-quicklisp-loaded
                #:quickload-library)
  (:import-from #:tome.notebook
                #:*default-notebook-file*
                #:add-cell
                #:cell-copy-data
                #:cell-output-hidden-p
                #:cell-type
                #:clear-notebook-outputs
                #:delete-cell
                #:duplicate-cell
                #:find-cell
                #:load-notebook
                #:make-notebook
                #:move-cell
                #:next-execution-count
                #:normalize-cell-type
                #:paste-cell
                #:notebook-abstract
                #:notebook-authors
                #:notebook-keywords
                #:notebook-execution-count
                #:notebook-language
                #:notebook-path
                #:notebook-title
                #:save-notebook
                #:set-notebook-outputs-hidden
                #:update-cell)
  (:import-from #:tome.render
                #:render-notebook-page
                #:render-stylesheet)
  (:export
   #:*auth-token*
   #:*notebook*
   #:main
   #:start-tome
   #:stop-tome))

(defpackage #:tome
  (:use #:cl)
  (:import-from #:tome.server
                #:main
                #:start-tome
                #:stop-tome)
  (:export
   #:main
   #:start-tome
   #:stop-tome))

(defpackage #:tome-user
  (:use #:cl))
