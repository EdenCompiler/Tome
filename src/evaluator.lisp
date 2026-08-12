(in-package #:tome.evaluator)

(defparameter *sandbox-enabled* t)
(defparameter *evaluation-timeout-seconds* 5)

(defparameter *blocked-operator-names*
  '("APPLY"
    "COMPILE"
    "COMPILE-FILE"
    "DELETE-FILE"
    "ENSURE-DIRECTORIES-EXIST"
    "EVAL"
    "EXIT"
    "FUNCALL"
    "LOAD"
    "OPEN"
    "QUIT"
    "READ"
    "READ-FROM-STRING"
    "FDEFINITION"
    "FIND-SYMBOL"
    "INTERN"
    "RENAME-FILE"
    "RUN-PROGRAM"
    "RUN-SHELL-COMMAND"
    "SAVE-LISP-AND-DIE"
    "SHELL"
    "SYMBOL-FUNCTION"
    "WITH-OPEN-FILE"))

(defun ensure-user-package ()
  (or (find-package "TOME-USER")
      (make-package "TOME-USER" :use '("CL"))))

(defun reset-evaluator ()
  (let ((package (find-package "TOME-USER")))
    (when package
      (delete-package package)))
  (ensure-user-package))

(defun format-values (values)
  (cond
    ((null values) "")
    ((null (rest values)) (format nil "=> ~S" (first values)))
    (t (with-output-to-string (stream)
         (format stream "=>")
         (dolist (value values)
           (format stream "~%~S" value))))))

(defun blocked-operator-p (operator)
  (and (symbolp operator)
       (member (string-upcase (symbol-name operator))
               *blocked-operator-names*
               :test #'string=)))

(defun blocked-function-designator-p (form)
  (and (consp form)
       (member (first form) '(function quote))
       (blocked-operator-p (second form))))

(defun sandbox-safe-form-p (form)
  (cond
    ((atom form) t)
    ((blocked-operator-p (first form)) nil)
    ((blocked-function-designator-p form) nil)
    (t (every #'sandbox-safe-form-p form))))

(defun read-forms (source)
  (let ((*read-eval* nil)
        (forms nil))
    (with-input-from-string (stream source)
      (loop for form = (read stream nil stream)
            until (eq form stream)
            do (push form forms)))
    (nreverse forms)))

(defun assert-sandbox-safe (forms)
  (when *sandbox-enabled*
    (dolist (form forms)
      (unless (sandbox-safe-form-p form)
        (error "Sandbox blocked a form that uses file, process, dynamic evaluation, or function-dispatch primitives.")))))

(defun call-with-evaluation-timeout (thunk)
  (if (and *evaluation-timeout-seconds*
           (plusp *evaluation-timeout-seconds*))
      (sb-ext:with-timeout *evaluation-timeout-seconds*
        (funcall thunk))
      (funcall thunk)))

(defun error-report (condition)
  (with-output-to-string (out)
    (format out "~A~%~%Backtrace:~%" condition)
    (sb-debug:backtrace 20 out)))

(defun evaluate-string (source)
  (let ((standard-output (make-string-output-stream))
        (error-output (make-string-output-stream))
        (last-values nil)
        (saw-form-p nil))
    (handler-case
        (let* ((*package* (ensure-user-package))
               (forms (read-forms source)))
          (assert-sandbox-safe forms)
          (call-with-evaluation-timeout
           (lambda ()
             (let ((*standard-output* standard-output)
                   (*error-output* error-output)
                   (*trace-output* standard-output))
               (dolist (form forms)
                 (setf saw-form-p t
                       last-values (multiple-value-list (eval form)))))))
          (let* ((printed-output (get-output-stream-string standard-output))
                 (printed-error (get-output-stream-string error-output))
                 (value-output (if saw-form-p (format-values last-values) ""))
                 (combined-output (cond
                                    ((and (plusp (length printed-output))
                                          (plusp (length value-output)))
                                     (format nil "~A~%~A" printed-output value-output))
                                    ((plusp (length printed-output)) printed-output)
                                    (t value-output))))
            (values :ok combined-output
                    (if (plusp (length printed-error)) printed-error nil))))
      (error (condition)
        (values :error
                (get-output-stream-string standard-output)
                (error-report condition))))))

(defun evaluate-cell (cell &key execution-count)
  (if (eq (cell-type cell) :code)
      (multiple-value-bind (status output error) (evaluate-string (cell-content cell))
        (mark-cell-output cell status output error execution-count))
      (mark-cell-output cell :ok "" nil)))
