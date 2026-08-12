(in-package #:tome.export)

(defun blank-string-p (value)
  (zerop (length (string-trim '(#\Space #\Tab #\Newline #\Return)
                              (or value "")))))

(defun markdown-heading-p (line)
  (and (plusp (length line))
       (char= (char line 0) #\#)))

(defun markdown-line-level (line)
  (loop for char across line
        while (char= char #\#)
        count char))

(defun strip-markdown-heading (line)
  (let ((level (markdown-line-level line)))
    (string-trim '(#\Space #\Tab) (subseq line level))))

(defun markdown-fence (language content)
  (format nil "```~A~%~A~%```~%" language (or content "")))

(defun write-metadata-markdown (notebook out)
  (format out "# ~A~%~%" (notebook-title notebook))
  (unless (blank-string-p (notebook-authors notebook))
    (format out "**Authors:** ~A~%~%" (notebook-authors notebook)))
  (unless (blank-string-p (notebook-abstract notebook))
    (format out "## Abstract~%~A~%~%" (notebook-abstract notebook)))
  (unless (blank-string-p (notebook-keywords notebook))
    (format out "**Keywords:** ~A~%~%" (notebook-keywords notebook))))

(defun cell->markdown (cell)
  (with-output-to-string (out)
    (case (cell-type cell)
      (:section
       (unless (blank-string-p (cell-content cell))
         (format out "## ~A~%~%" (cell-content cell))))
      (:bibliography
       (format out "## References~%~A~%~%" (cell-content cell)))
      (:markdown
       (format out "~A~%~%" (cell-content cell)))
      (:raw
       (format out "~A~%~%" (cell-content cell)))
      (:code
       (write-string (markdown-fence "lisp" (cell-content cell)) out)
       (when (or (plusp (length (cell-output cell))) (cell-error-message cell))
         (write-string (markdown-fence "text"
                                       (if (cell-error-message cell)
                                           (format nil "~A~%~A"
                                                   (cell-output cell)
                                                   (cell-error-message cell))
                                           (cell-output cell)))
                       out))
       (terpri out))
      (:image
       (multiple-value-bind (source caption)
           (image-cell-parts (cell-content cell))
         (if (blank-string-p source)
             (format out "<!-- Empty image cell -->~%~%")
             (format out "![~A](~A)~%~%"
                     (if (blank-string-p caption) "Image" caption)
                     source))))
      (:plot
       (write-string (markdown-fence "csv" (cell-content cell)) out))
      (t
       (format out "```~A~%~A~%```~%~%"
               (string-downcase (symbol-name (cell-type cell)))
               (cell-content cell))))))

(defun export-notebook-as-markdown (notebook)
  (with-output-to-string (out)
    (write-metadata-markdown notebook out)
    (dolist (cell (notebook-cells notebook))
      (write-string (cell->markdown cell) out))))

(defun write-metadata-html (notebook out)
  (format out "<header class=\"paper-header\"><h1>~A</h1>"
          (html-escape (notebook-title notebook)))
  (unless (blank-string-p (notebook-authors notebook))
    (format out "<p class=\"authors\">~A</p>" (html-escape (notebook-authors notebook))))
  (unless (blank-string-p (notebook-abstract notebook))
    (format out "<section class=\"abstract\"><h2>Abstract</h2><p>~A</p></section>"
            (html-escape (notebook-abstract notebook))))
  (unless (blank-string-p (notebook-keywords notebook))
    (format out "<p class=\"keywords\"><strong>Keywords:</strong> ~A</p>"
            (html-escape (notebook-keywords notebook))))
  (write-string "</header>" out))

(defun cell->html (cell language)
  (with-output-to-string (out)
    (case (cell-type cell)
      (:section
       (unless (blank-string-p (cell-content cell))
         (format out "<h2>~A</h2>" (html-escape (cell-content cell)))))
      (:bibliography
       (format out "<section class=\"references\"><h2>References</h2>~A</section>"
               (markdown-to-html (cell-content cell))))
      (:markdown
       (write-string (markdown-to-html (cell-content cell)) out))
      (:raw
       (format out "<pre class=\"raw-cell\">~A</pre>"
               (html-escape (cell-content cell))))
      (:image
       (write-string (render-image-cell (cell-content cell)) out))
      (:plot
       (write-string (render-plot-cell (cell-content cell)) out))
      (:code
       (format out "<figure class=\"code-cell\"><figcaption>Common Lisp</figcaption><pre><code>~A</code></pre>"
               (html-escape (cell-content cell)))
       (when (plusp (length (cell-output cell)))
         (format out "<figcaption>Output</figcaption><pre class=\"output\">~A</pre>"
                 (html-escape (cell-output cell))))
       (when (cell-error-message cell)
         (format out "<figcaption>Error</figcaption><pre class=\"error\">~A</pre>"
                 (html-escape (cell-error-message cell))))
       (write-string "</figure>" out))
      (t
       (write-string
        (or (render-plugin-cell cell language)
            (format nil "<pre class=\"raw-cell\">~A</pre>"
                    (html-escape (cell-content cell))))
        out)))))

(defun export-notebook-as-html (notebook)
  (with-output-to-string (out)
    (write-string "<!doctype html><html lang=\"" out)
    (write-string (if (eq (notebook-language notebook) :pt-br) "pt-BR" "en") out)
    (write-string "\"><head><meta charset=\"utf-8\">" out)
    (write-string "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">" out)
    (format out "<title>~A</title>" (html-escape (notebook-title notebook)))
    (write-string "<style>
body {
  margin: 0;
  background: #f4f5f7;
  color: #171d24;
  font-family: Georgia, \"Times New Roman\", serif;
  line-height: 1.58;
}
article {
  max-width: 840px;
  margin: 0 auto;
  padding: 48px 24px 72px;
  background: #ffffff;
}
h1, h2, h3, h4 {
  font-family: Arial, sans-serif;
  line-height: 1.2;
}
h1 {
  font-size: 40px;
  letter-spacing: 0;
  margin: 0 0 12px;
}
h2 {
  margin-top: 32px;
}
.authors, .keywords {
  font-family: Arial, sans-serif;
  color: #4b5866;
}
.abstract {
  border-top: 1px solid #d9dee5;
  border-bottom: 1px solid #d9dee5;
  margin: 24px 0;
  padding: 16px 0;
}
.code-cell {
  margin: 24px 0;
}
.raw-cell {
  background: #fbfbfb;
  color: #171d24;
}
pre {
  overflow: auto;
  padding: 14px;
  border-radius: 6px;
  background: #101820;
  color: #eef6ff;
}
.output {
  background: #eef2f6;
  color: #171d24;
}
.error {
  background: #fff1f1;
  color: #8b2525;
}
.image-output img {
  max-width: 100%;
  height: auto;
}
.plot-svg {
  width: 100%;
  max-width: 720px;
  height: auto;
}
.plot-svg rect {
  fill: #ffffff;
  stroke: #d9dee5;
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
</style></head><body><article>" out)
    (write-metadata-html notebook out)
    (dolist (cell (notebook-cells notebook))
      (write-string (cell->html cell (notebook-language notebook)) out))
    (write-string "</article></body></html>" out)))

(defun latex-metadata (notebook out)
  (format out "\\title{~A}~%" (text-to-latex (notebook-title notebook)))
  (unless (blank-string-p (notebook-authors notebook))
    (format out "\\author{~A}~%" (text-to-latex (notebook-authors notebook))))
  (write-string "\\date{}" out)
  (terpri out)
  (write-string "\\maketitle" out)
  (terpri out)
  (unless (blank-string-p (notebook-abstract notebook))
    (format out "\\begin{abstract}~%~A~%\\end{abstract}~%~%"
            (text-to-latex (notebook-abstract notebook))))
  (unless (blank-string-p (notebook-keywords notebook))
    (format out "\\noindent\\textbf{Keywords:} ~A~%~%"
            (text-to-latex (notebook-keywords notebook)))))

(defun cell->latex (cell)
  (with-output-to-string (out)
    (case (cell-type cell)
      (:section
       (unless (blank-string-p (cell-content cell))
         (format out "\\section{~A}~%~%"
                 (text-to-latex (cell-content cell)))))
      (:bibliography
       (format out "\\section*{References}~%~A~%"
               (markdown-to-latex (cell-content cell))))
      (:markdown
       (write-string (markdown-to-latex (cell-content cell)) out))
      (:raw
       (format out "\\begin{verbatim}~%~A~%\\end{verbatim}~%~%"
               (cell-content cell)))
      (:image
       (format out "\\begin{figure}[h]~%\\centering~%\\texttt{~A}~%\\end{figure}~%~%"
               (text-to-latex (cell-content cell))))
      (:plot
       (format out "\\begin{verbatim}~%~A~%\\end{verbatim}~%~%"
               (cell-content cell)))
      (:code
       (format out "\\begin{verbatim}~%~A~%\\end{verbatim}~%~%"
               (cell-content cell))
       (when (plusp (length (cell-output cell)))
         (format out "\\begin{verbatim}~%~A~%\\end{verbatim}~%~%"
                 (cell-output cell)))
       (when (cell-error-message cell)
         (format out "\\begin{verbatim}~%~A~%\\end{verbatim}~%~%"
                 (cell-error-message cell))))
      (t
       (format out "\\begin{verbatim}~%~A~%\\end{verbatim}~%~%"
               (cell-content cell))))))

(defun export-notebook-as-latex (notebook)
  (with-output-to-string (out)
    (write-string "\\documentclass{article}" out)
    (terpri out)
    (write-string "\\usepackage[utf8]{inputenc}" out)
    (terpri out)
    (write-string "\\usepackage[T1]{fontenc}" out)
    (terpri out)
    (write-string "\\usepackage{hyperref}" out)
    (terpri out)
    (write-string "\\begin{document}" out)
    (terpri out)
    (latex-metadata notebook out)
    (dolist (cell (notebook-cells notebook))
      (write-string (cell->latex cell) out))
    (write-string "\\end{document}" out)
    (terpri out)))

(defun pdf-safe-string (text)
  (with-output-to-string (out)
    (loop for char across (or text "")
          do (cond
               ((char= char #\\) (write-string "\\\\" out))
               ((char= char #\() (write-string "\\(" out))
               ((char= char #\)) (write-string "\\)" out))
               ((<= 32 (char-code char) 126) (write-char char out))
               (t (write-char #\? out))))))

(defun wrapped-lines (text &optional (width 86))
  (loop for raw-line in (tome.util:split-string (or text "") #\Newline)
        append (if (<= (length raw-line) width)
                   (list raw-line)
                   (loop for start from 0 below (length raw-line) by width
                         collect (subseq raw-line
                                         start
                                         (min (length raw-line)
                                              (+ start width)))))))

(defun pdf-page-text (notebook)
  (let ((lines (wrapped-lines (export-notebook-as-markdown notebook))))
    (subseq lines 0 (min (length lines) 42))))

(defun pdf-object (number body)
  (format nil "~D 0 obj~%~A~%endobj~%" number body))

(defun export-notebook-as-pdf (notebook)
  "Return a small, dependency-free PDF preview for the current tome.

The PDF path is intentionally simple so Tome can export a PDF without external
programs. LaTeX export is the richer route for publication-quality documents.
"
  (let* ((content-stream
           (with-output-to-string (out)
             (write-string "BT /F1 11 Tf 50 770 Td 13 TL" out)
             (terpri out)
             (dolist (line (pdf-page-text notebook))
               (format out "(~A) Tj T*~%" (pdf-safe-string line)))
             (write-string "ET" out)))
         (objects
           (list
            (pdf-object 1 "<< /Type /Catalog /Pages 2 0 R >>")
            (pdf-object 2 "<< /Type /Pages /Kids [3 0 R] /Count 1 >>")
            (pdf-object 3 "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>")
            (pdf-object 4 "<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>")
            (pdf-object 5
                        (format nil "<< /Length ~D >>~%stream~%~A~%endstream"
                                (length content-stream)
                                content-stream)))))
    (with-output-to-string (out)
      (let ((offsets nil)
            (position 0)
            (header "%PDF-1.4%"))
        (write-string header out)
        (terpri out)
        (incf position (1+ (length header)))
        (dolist (object objects)
          (push position offsets)
          (write-string object out)
          (incf position (length object)))
        (let ((xref-position position)
              (offsets (nreverse offsets)))
          (format out "xref~%0 ~D~%0000000000 65535 f ~%" (1+ (length objects)))
          (dolist (offset offsets)
            (format out "~10,'0D 00000 n ~%" offset))
          (format out "trailer~%<< /Size ~D /Root 1 0 R >>~%startxref~%~D~%%%EOF~%"
                  (1+ (length objects))
                  xref-position))))))
