(in-package #:tome.markdown)

(defun replace-delimited (text marker open close)
  (with-output-to-string (out)
    (loop with start = 0
          for left = (search marker text :start2 start)
          do (if left
                 (let ((right (search marker text :start2 (+ left (length marker)))))
                   (if right
                       (progn
                         (write-string text out :start start :end left)
                         (write-string open out)
                         (write-string text out
                                       :start (+ left (length marker))
                                       :end right)
                         (write-string close out)
                         (setf start (+ right (length marker))))
                       (progn
                         (write-string text out :start start)
                         (return))))
                 (progn
                   (write-string text out :start start)
                   (return))))))

(defun render-emphasis (text)
  (let ((escaped (html-escape text)))
    (setf escaped (replace-delimited escaped "**" "<strong>" "</strong>"))
    (setf escaped (replace-delimited escaped "__" "<strong>" "</strong>"))
    (setf escaped (replace-delimited escaped "*" "<em>" "</em>"))
    (replace-delimited escaped "_" "<em>" "</em>")))

(defun safe-link-target (target)
  (let ((trimmed (trim target)))
    (if (or (string-prefix-p "http://" trimmed)
            (string-prefix-p "https://" trimmed)
            (string-prefix-p "/" trimmed)
            (string-prefix-p "#" trimmed)
            (string-prefix-p "mailto:" trimmed))
        trimmed
        "#")))

(defun write-inline-html (text out)
  (loop with index = 0
        while (< index (length text))
        do (cond
             ((char= (char text index) #\`)
              (let ((end (position #\` text :start (1+ index))))
                (if end
                    (progn
                      (format out "<code>~A</code>"
                              (html-escape (subseq text (1+ index) end)))
                      (setf index (1+ end)))
                    (progn
                      (write-string (render-emphasis (subseq text index)) out)
                      (setf index (length text))))))
             ((and (< (1+ index) (length text))
                   (char= (char text index) #\!)
                   (char= (char text (1+ index)) #\[))
              (let* ((alt-start (+ index 2))
                     (alt-end (position #\] text :start alt-start)))
                (if (and alt-end
                         (< (1+ alt-end) (length text))
                         (char= (char text (1+ alt-end)) #\())
                    (let ((url-end (position #\) text :start (+ alt-end 2))))
                      (if url-end
                          (progn
                            (format out "<img src=\"~A\" alt=\"~A\">"
                                    (html-escape
                                     (safe-link-target
                                      (subseq text (+ alt-end 2) url-end)))
                                    (html-escape (subseq text alt-start alt-end)))
                            (setf index (1+ url-end)))
                          (progn
                            (write-string (render-emphasis (subseq text index)) out)
                            (setf index (length text)))))
                    (progn
                      (write-string (render-emphasis (subseq text index)) out)
                      (setf index (length text))))))
             ((char= (char text index) #\[)
              (let ((label-end (position #\] text :start (1+ index))))
                (if (and label-end
                         (< (1+ label-end) (length text))
                         (char= (char text (1+ label-end)) #\())
                    (let ((url-end (position #\) text :start (+ label-end 2))))
                      (if url-end
                          (progn
                            (format out "<a href=\"~A\">~A</a>"
                                    (html-escape
                                     (safe-link-target
                                      (subseq text (+ label-end 2) url-end)))
                                    (render-emphasis
                                     (subseq text (1+ index) label-end)))
                            (setf index (1+ url-end)))
                          (progn
                            (write-string (render-emphasis (subseq text index)) out)
                            (setf index (length text)))))
                    (progn
                      (write-string (render-emphasis (subseq text index)) out)
                      (setf index (length text))))))
             (t
              (let ((next (or (position-if (lambda (char)
                                             (member char '(#\` #\[ #\!)))
                                           text
                                           :start (1+ index))
                              (length text))))
                (write-string (render-emphasis (subseq text index next)) out)
                (setf index next))))))

(defun inline-html (text)
  (with-output-to-string (out)
    (write-inline-html (or text "") out)))

(defun heading-level (line)
  (let ((count 0))
    (loop while (and (< count (length line))
                     (char= (char line count) #\#)
                     (< count 6))
          do (incf count))
    (when (and (plusp count)
               (< count (length line))
               (char= (char line count) #\Space))
      count)))

(defun unordered-list-line-p (line)
  (or (string-prefix-p "- " line)
      (string-prefix-p "* " line)))

(defun ordered-list-line-p (line)
  (let ((dot (position #\. line)))
    (and dot
         (< (1+ dot) (length line))
         (char= (char line (1+ dot)) #\Space)
         (plusp dot)
         (loop for index below dot
               always (digit-char-p (char line index))))))

(defun blockquote-line-p (line)
  (string-prefix-p "> " line))

(defun thematic-break-p (line)
  (member (trim line) '("---" "***" "___") :test #'string=))

(defun special-block-line-p (line)
  (or (blank-string-p line)
      (heading-level line)
      (string-prefix-p "```" line)
      (unordered-list-line-p line)
      (ordered-list-line-p line)
      (blockquote-line-p line)
      (thematic-break-p line)))

(defun write-list-html (lines out ordered-p)
  (write-string (if ordered-p "<ol>" "<ul>") out)
  (dolist (line lines)
    (let* ((start (if ordered-p
                      (+ 2 (position #\. line))
                      2))
           (item (subseq line start)))
      (format out "<li>~A</li>" (inline-html item))))
  (write-string (if ordered-p "</ol>" "</ul>") out))

(defun write-code-block-html (language code-lines out)
  (format out "<pre><code class=\"language-~A\">~A</code></pre>"
          (html-escape (trim language))
          (html-escape
           (with-output-to-string (code)
             (loop for line in (nreverse code-lines)
                   for first = t then nil
                   unless first do (terpri code)
                   do (write-string line code))))))

(defun markdown-to-html (content)
  (let ((lines (split-string (or content "") #\Newline)))
    (with-output-to-string (out)
      (loop with index = 0
            while (< index (length lines))
            for line = (nth index lines)
            do (cond
                 ((blank-string-p line)
                  (incf index))
                 ((string-prefix-p "```" line)
                  (let ((language (subseq line 3))
                        (code-lines nil))
                    (incf index)
                    (loop while (and (< index (length lines))
                                     (not (string-prefix-p "```" (nth index lines))))
                          do (push (nth index lines) code-lines)
                             (incf index))
                    (when (< index (length lines))
                      (incf index))
                    (write-code-block-html language code-lines out)))
                 ((heading-level line)
                  (let ((level (heading-level line)))
                    (format out "<h~D>~A</h~D>"
                            level
                            (inline-html (subseq line (1+ level)))
                            level))
                  (incf index))
                 ((thematic-break-p line)
                  (write-string "<hr>" out)
                  (incf index))
                 ((or (unordered-list-line-p line) (ordered-list-line-p line))
                  (let ((ordered-p (ordered-list-line-p line))
                        (items nil))
                    (loop while (and (< index (length lines))
                                     (if ordered-p
                                         (ordered-list-line-p (nth index lines))
                                         (unordered-list-line-p (nth index lines))))
                          do (push (nth index lines) items)
                             (incf index))
                    (write-list-html (nreverse items) out ordered-p)))
                 ((blockquote-line-p line)
                  (let ((quote-lines nil))
                    (loop while (and (< index (length lines))
                                     (blockquote-line-p (nth index lines)))
                          do (push (subseq (nth index lines) 2) quote-lines)
                             (incf index))
                    (format out "<blockquote>~A</blockquote>"
                            (markdown-to-html
                             (with-output-to-string (quote)
                               (loop for quote-line in (nreverse quote-lines)
                                     for first = t then nil
                                     unless first do (terpri quote)
                                     do (write-string quote-line quote)))))))
                 (t
                  (let ((paragraph nil))
                    (loop while (and (< index (length lines))
                                     (not (special-block-line-p (nth index lines))))
                          do (push (trim (nth index lines)) paragraph)
                             (incf index))
                    (format out "<p>~A</p>"
                            (inline-html
                             (format nil "~{~A~^ ~}" (nreverse paragraph)))))))))))

(defun text-to-latex (text)
  (with-output-to-string (out)
    (loop for char across (or text "")
          do (case char
               (#\\ (write-string "\\textbackslash{}" out))
               (#\{ (write-string "\\{" out))
               (#\} (write-string "\\}" out))
               (#\$ (write-string "\\$" out))
               (#\& (write-string "\\&" out))
               (#\% (write-string "\\%" out))
               (#\# (write-string "\\#" out))
               (#\_ (write-string "\\_" out))
               (#\^ (write-string "\\textasciicircum{}" out))
               (#\~ (write-string "\\textasciitilde{}" out))
               (t (write-char char out))))))

(defun strip-inline-markers (text)
  (with-output-to-string (out)
    (loop for char across (or text "")
          unless (member char '(#\* #\`))
            do (write-char char out))))

(defun markdown-to-latex (content)
  (with-output-to-string (out)
    (loop with lines = (split-string (or content "") #\Newline)
          with index = 0
          while (< index (length lines))
          for line = (nth index lines)
          do (cond
               ((blank-string-p line)
                (terpri out)
                (incf index))
               ((string-prefix-p "```" line)
                (write-string "\\begin{verbatim}" out)
                (terpri out)
                (incf index)
                (loop while (and (< index (length lines))
                                 (not (string-prefix-p "```" (nth index lines))))
                      do (write-string (nth index lines) out)
                         (terpri out)
                         (incf index))
                (when (< index (length lines))
                  (incf index))
                (write-string "\\end{verbatim}" out)
                (terpri out))
               ((heading-level line)
                (let* ((level (heading-level line))
                       (command (case level
                                  (1 "section")
                                  (2 "subsection")
                                  (3 "subsubsection")
                                  (t "paragraph"))))
                  (format out "\\~A{~A}~%~%"
                          command
                          (text-to-latex
                           (strip-inline-markers (subseq line (1+ level))))))
                (incf index))
               ((unordered-list-line-p line)
                (write-string "\\begin{itemize}" out)
                (terpri out)
                (loop while (and (< index (length lines))
                                 (unordered-list-line-p (nth index lines)))
                      do (format out "\\item ~A~%"
                                 (text-to-latex
                                  (strip-inline-markers
                                   (subseq (nth index lines) 2))))
                         (incf index))
                (write-string "\\end{itemize}" out)
                (terpri out))
               ((ordered-list-line-p line)
                (write-string "\\begin{enumerate}" out)
                (terpri out)
                (loop while (and (< index (length lines))
                                 (ordered-list-line-p (nth index lines)))
                      do (let* ((dot (position #\. (nth index lines)))
                                (item (subseq (nth index lines) (+ dot 2))))
                           (format out "\\item ~A~%"
                                   (text-to-latex
                                    (strip-inline-markers item))))
                         (incf index))
                (write-string "\\end{enumerate}" out)
                (terpri out))
               (t
                (write-string
                 (text-to-latex (strip-inline-markers line))
                 out)
                (terpri out)
                (incf index))))))
