(in-package #:tome.media)

(defun first-content-line (content)
  (find-if-not #'blank-string-p (split-string (or content "") #\Newline)))

(defun safe-image-source (source)
  (let ((source (trim source)))
    (if (or (string-prefix-p "http://" source)
            (string-prefix-p "https://" source)
            (string-prefix-p "/files/" source)
            (string-prefix-p "data:image/" source))
        source
        "")))

(defun image-cell-parts (content)
  (let* ((lines (split-string (or content "") #\Newline))
         (source (safe-image-source (or (first-content-line content) "")))
         (caption-lines (remove-if #'blank-string-p (rest lines)))
         (caption (format nil "~{~A~^ ~}" caption-lines)))
    (values source caption)))

(defun render-image-cell (content &key (class "image-output"))
  (multiple-value-bind (source caption)
      (image-cell-parts content)
    (if (blank-string-p source)
        "<div class=\"empty-media\">No image source.</div>"
        (with-output-to-string (out)
          (format out "<figure class=\"~A\"><img src=\"~A\" alt=\"\">"
                  (html-escape class)
                  (html-escape source))
          (unless (blank-string-p caption)
            (format out "<figcaption>~A</figcaption>"
                    (html-escape caption)))
          (write-string "</figure>" out)))))

(defun read-number (text)
  (let ((*read-eval* nil))
    (handler-case
        (let ((value (read-from-string (trim text) nil nil)))
          (when (numberp value)
            (float value)))
      (error () nil))))

(defun parse-plot-line (line)
  (let ((comma (position #\, line)))
    (when comma
      (let ((x (read-number (subseq line 0 comma)))
            (y (read-number (subseq line (1+ comma)))))
        (when (and x y)
          (cons x y))))))

(defun plot-points (content)
  (loop for line in (split-string (or content "") #\Newline)
        for trimmed = (trim line)
        for point = (unless (or (blank-string-p trimmed)
                                (string-prefix-p "#" trimmed)
                                (search ":" trimmed))
                      (parse-plot-line trimmed))
        when point collect point))

(defun span-value (minimum maximum)
  (let ((span (- maximum minimum)))
    (if (zerop span) 1.0 span)))

(defun point-x (point min-x max-x width padding)
  (+ padding
     (* (- width (* 2 padding))
        (/ (- (car point) min-x)
           (span-value min-x max-x)))))

(defun point-y (point min-y max-y height padding)
  (- height
     padding
     (* (- height (* 2 padding))
        (/ (- (cdr point) min-y)
           (span-value min-y max-y)))))

(defun plot-to-svg (content &key (width 640) (height 300))
  (let ((points (plot-points content))
        (padding 36))
    (if (< (length points) 2)
        "<div class=\"empty-media\">Need at least two x,y points.</div>"
        (let* ((xs (mapcar #'car points))
               (ys (mapcar #'cdr points))
               (min-x (reduce #'min xs))
               (max-x (reduce #'max xs))
               (min-y (reduce #'min ys))
               (max-y (reduce #'max ys)))
          (with-output-to-string (out)
            (format out "<svg class=\"plot-svg\" viewBox=\"0 0 ~D ~D\" role=\"img\" aria-label=\"Plot\">"
                    width height)
            (format out "<rect x=\"0\" y=\"0\" width=\"~D\" height=\"~D\"></rect>"
                    width height)
            (format out "<line class=\"plot-axis\" x1=\"~D\" y1=\"~D\" x2=\"~D\" y2=\"~D\"></line>"
                    padding (- height padding) (- width padding) (- height padding))
            (format out "<line class=\"plot-axis\" x1=\"~D\" y1=\"~D\" x2=\"~D\" y2=\"~D\"></line>"
                    padding padding padding (- height padding))
            (write-string "<polyline class=\"plot-line\" points=\"" out)
            (dolist (point points)
              (format out "~,2F,~,2F "
                      (point-x point min-x max-x width padding)
                      (point-y point min-y max-y height padding)))
            (write-string "\"></polyline>" out)
            (dolist (point points)
              (format out "<circle class=\"plot-point\" cx=\"~,2F\" cy=\"~,2F\" r=\"3\"></circle>"
                      (point-x point min-x max-x width padding)
                      (point-y point min-y max-y height padding)))
            (format out "<text class=\"plot-label\" x=\"~D\" y=\"~D\">~A .. ~A</text>"
                    padding (- height 8) min-x max-x)
            (format out "<text class=\"plot-label\" x=\"~D\" y=\"18\">~A .. ~A</text>"
                    padding min-y max-y)
            (write-string "</svg>" out))))))

(defun render-plot-cell (content)
  (format nil "<div class=\"plot-output\">~A</div>" (plot-to-svg content)))
