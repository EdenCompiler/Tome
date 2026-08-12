(in-package #:tome.plugins)

(defstruct cell-type-definition
  type
  label
  renderer)

(defvar *cell-type-definitions* (make-hash-table :test #'eq))

(defun normalize-plugin-cell-type (type)
  (etypecase type
    (keyword type)
    (symbol (intern (string-upcase (symbol-name type)) "KEYWORD"))
    (string (intern (string-upcase type) "KEYWORD"))))

(defun register-cell-type (type &key label renderer)
  "Register a cell type that can be used by Tome notebooks.

RENDERER is a function of two arguments, the cell and the UI language. It must
return HTML. Plugins are regular Lisp files and can call this function after
the Tome system has loaded.
"
  (let ((type (normalize-plugin-cell-type type)))
    (setf (gethash type *cell-type-definitions*)
          (make-cell-type-definition :type type
                                     :label (or label (string-capitalize type))
                                     :renderer renderer))
    (pushnew type *cell-types*)
    type))

(defun unregister-cell-type (type)
  (let ((type (normalize-plugin-cell-type type)))
    (remhash type *cell-type-definitions*)
    (setf *cell-types* (remove type *cell-types*))
    type))

(defun list-cell-types ()
  *cell-types*)

(defun cell-type-definition-for (type)
  (gethash (normalize-plugin-cell-type type) *cell-type-definitions*))

(defun cell-type-label (type language fallback)
  (declare (ignore language))
  (let ((definition (cell-type-definition-for type)))
    (if definition
        (cell-type-definition-label definition)
        fallback)))

(defun cell-type-renderer (type)
  (let ((definition (cell-type-definition-for type)))
    (and definition (cell-type-definition-renderer definition))))

(defun render-plugin-cell (cell language)
  (let ((renderer (cell-type-renderer (cell-type cell))))
    (when renderer
      (funcall renderer cell language))))
