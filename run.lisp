(require :asdf)

(defparameter *tome-root*
  (make-pathname :name nil :type nil :defaults *load-truename*))

(asdf:load-asd (merge-pathnames "tome.asd" *tome-root*))
(asdf:load-system :tome)
(tome:main)
