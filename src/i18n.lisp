(in-package #:tome.i18n)

(defparameter *default-language* :en)
(defparameter *translations* nil)

(defun register-language (language translations)
  (let ((language (normalize-language language)))
    (setf *translations*
          (acons language translations
                 (remove language *translations* :key #'first :test #'eq))))
  language)

(defun supported-languages ()
  (mapcar #'first (reverse *translations*)))

(defun normalize-language (language)
  (let* ((raw (etypecase language
                (keyword (string-downcase (symbol-name language)))
                (symbol (string-downcase (symbol-name language)))
                (string (string-downcase language))))
         (normalized (substitute #\- #\_ raw)))
    (cond
      ((member normalized '("pt" "pt-br" "pt_br") :test #'string=) :pt-br)
      ((member normalized '("en" "en-us" "en-gb") :test #'string=) :en)
      (t *default-language*))))

(defun language-label (language)
  (ecase (normalize-language language)
    (:en "English")
    (:pt-br "Português (Brasil)")))

(defun translation-table (language)
  (rest (assoc (normalize-language language) *translations*)))

(defun text (key &optional (language *default-language*) &rest format-arguments)
  (let* ((normalized-key (keywordize key))
         (table (translation-table language))
         (fallback-table (translation-table *default-language*))
         (value (or (cdr (assoc normalized-key table))
                    (cdr (assoc normalized-key fallback-table))
                    (string-capitalize (symbol-name normalized-key)))))
    (if format-arguments
        (apply #'format nil value format-arguments)
        value)))
