(asdf:defsystem #:tome
  :description "Tome, a local SBCL notebook written in Common Lisp."
  :author "Bruno"
  :license "MIT"
  :version "0.1.0"
  :serial t
  :depends-on (#:sb-bsd-sockets)
  :components
  ((:file "package")
   (:module "src"
    :serial t
    :components
    ((:file "util")
     (:file "i18n")
     (:module "languages"
      :serial t
      :components
      ((:file "en")
       (:file "pt-br")))
     (:file "quicklisp")
     (:file "notebook")
     (:file "analysis")
     (:file "evaluator")
     (:file "http")
     (:file "markdown")
     (:file "media")
     (:file "plugins")
     (:file "dialogs")
     (:file "render")
     (:file "export")
     (:file "server")))))
