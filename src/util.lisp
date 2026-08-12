(in-package #:tome.util)

(defun trim (string)
  (string-trim '(#\Space #\Tab #\Newline #\Return) (or string "")))

(defun blank-string-p (string)
  (zerop (length (trim string))))

(defun ensure-list (value)
  (if (listp value) value (list value)))

(defun keywordize (value)
  (etypecase value
    (keyword value)
    (symbol (intern (string-upcase (symbol-name value)) "KEYWORD"))
    (string (intern (string-upcase value) "KEYWORD"))))

(defun string-prefix-p (prefix string &key (test #'char-equal))
  (let ((prefix-length (length prefix))
        (string-length (length string)))
    (and (<= prefix-length string-length)
         (loop for index below prefix-length
               always (funcall test (char prefix index) (char string index))))))

(defun split-string (string delimiter)
  (let ((pieces nil)
        (start 0)
        (length (length string)))
    (loop for index from 0 below length
          when (char= (char string index) delimiter)
            do (push (subseq string start index) pieces)
               (setf start (1+ index)))
    (push (subseq string start) pieces)
    (nreverse pieces)))

(defun read-file-string (path)
  (with-open-file (stream path :direction :input :external-format :utf-8)
    (let ((contents (make-string (file-length stream))))
      (read-sequence contents stream)
      contents)))

(defun write-file-string (path contents)
  (ensure-directories-exist path)
  (with-open-file (stream path
                          :direction :output
                          :if-exists :supersede
                          :if-does-not-exist :create
                          :external-format :utf-8)
    (write-string contents stream)))
