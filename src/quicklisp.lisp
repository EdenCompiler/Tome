(in-package #:tome.quicklisp)

(defparameter *quicklisp-setup-path* nil)
(defvar *last-load-error* nil)

(defun environment-variable (name)
  (sb-ext:posix-getenv name))

(defun quicklisp-setup-path ()
  (or *quicklisp-setup-path*
      (let ((configured (environment-variable "TOME_QUICKLISP_SETUP")))
        (if (and configured (not (blank-string-p configured)))
            (parse-namestring configured)
            (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname))))))

(defun quicklisp-quickload-symbol ()
  (let ((package (find-package "QL")))
    (when package
      (multiple-value-bind (symbol status) (find-symbol "QUICKLOAD" package)
        (when status
          symbol)))))

(defun quicklisp-loaded-p ()
  (and (quicklisp-quickload-symbol) t))

(defun ensure-quicklisp-loaded (&key path)
  (cond
    ((quicklisp-loaded-p)
     t)
    (t
     (let ((setup-path (or path (quicklisp-setup-path))))
       (setf *last-load-error* nil)
       (cond
         ((probe-file setup-path)
          (handler-case
              (progn
                (load setup-path :verbose nil)
                (quicklisp-loaded-p))
            (error (condition)
              (setf *last-load-error* condition)
              nil)))
         (t nil))))))

(defun quicklisp-status ()
  (cond
    ((quicklisp-loaded-p) :loaded)
    (*last-load-error* :error)
    ((probe-file (quicklisp-setup-path)) :installed)
    (t :missing)))

(defun quickload-library (system-name)
  (let ((system-name (trim system-name)))
    (when (blank-string-p system-name)
      (error "Quicklisp system name cannot be empty."))
    (unless (ensure-quicklisp-loaded)
      (error "Quicklisp is not available. Install Quicklisp or set TOME_QUICKLISP_SETUP."))
    (let ((quickload (quicklisp-quickload-symbol)))
      (unless quickload
        (error "Quicklisp loaded, but QL:QUICKLOAD was not found."))
      (funcall (symbol-function quickload) system-name)
      system-name)))
