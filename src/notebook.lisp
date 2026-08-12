(in-package #:tome.notebook)

(defparameter *tome-format-version* 4)

(defparameter *default-notebook-file*
  (merge-pathnames "pages/untitled.page" (uiop:getcwd)))

(defparameter *cell-types* '(:code :markdown :raw :section :bibliography :image :plot))

(defclass cell ()
  ((id
    :initarg :id
    :accessor cell-id)
   (type
    :initarg :type
    :initform :code
    :accessor cell-type)
   (content
    :initarg :content
    :initform ""
    :accessor cell-content)
   (tags
    :initarg :tags
    :initform nil
    :accessor cell-tags)
   (output
    :initarg :output
    :initform ""
    :accessor cell-output)
   (error
    :initarg :error
    :initform nil
    :accessor cell-error-message)
   (status
    :initarg :status
    :initform :idle
    :accessor cell-status)
   (execution-count
    :initarg :execution-count
    :initform nil
    :accessor cell-execution-count)
   (output-hidden-p
    :initarg :output-hidden-p
    :initform nil
    :accessor cell-output-hidden-p)))

(defclass notebook ()
  ((title
    :initarg :title
    :initform "Untitled Tome"
    :accessor notebook-title)
   (authors
    :initarg :authors
    :initform ""
    :accessor notebook-authors)
   (abstract
    :initarg :abstract
    :initform ""
    :accessor notebook-abstract)
   (keywords
    :initarg :keywords
    :initform ""
    :accessor notebook-keywords)
   (language
    :initarg :language
    :initform :en
    :accessor notebook-language)
   (format-version
    :initarg :format-version
    :initform 2
    :accessor notebook-format-version)
   (created-at
    :initarg :created-at
    :initform nil
    :accessor notebook-created-at)
   (updated-at
    :initarg :updated-at
    :initform nil
    :accessor notebook-updated-at)
   (execution-count
    :initarg :execution-count
    :initform 0
    :accessor notebook-execution-count)
   (cells
    :initarg :cells
    :initform nil
    :accessor notebook-cells)
   (next-cell-id
    :initarg :next-cell-id
    :initform 1
    :accessor notebook-next-cell-id)
   (path
    :initarg :path
    :initform nil
    :accessor notebook-path)))

(defun normalize-cell-type (type)
  (let ((type (etypecase type
                (keyword type)
                (symbol (intern (string-upcase (symbol-name type)) "KEYWORD"))
                (string (intern (string-upcase type) "KEYWORD")))))
    (if (member type *cell-types*)
        type
        :code)))

(defun parse-cell-tags (tags)
  (let ((raw-tags (cond
                    ((null tags) nil)
                    ((stringp tags) (split-string tags #\,))
                    ((listp tags) tags)
                    (t (list tags))))
        (seen (make-hash-table :test #'equalp))
        (parsed nil))
    (dolist (tag raw-tags (nreverse parsed))
      (let ((clean (trim (princ-to-string tag))))
        (unless (or (blank-string-p clean)
                    (gethash clean seen))
          (setf (gethash clean seen) t)
          (push clean parsed))))))

(defun cell-tags->string (cell)
  (with-output-to-string (out)
    (loop for tag in (cell-tags cell)
          for first-p = t then nil
          do (progn
               (unless first-p
                 (write-string ", " out))
               (write-string tag out)))))

(defun make-cell (&key id (type :code) (content "") (output "") error
                    (status :idle) execution-count output-hidden-p tags)
  (make-instance 'cell
                 :id id
                 :type (normalize-cell-type type)
                 :content content
                 :tags (parse-cell-tags tags)
                 :output output
                 :error error
                 :status status
                 :execution-count execution-count
                 :output-hidden-p output-hidden-p))

(defun timestamp-string (&optional (universal-time (get-universal-time)))
  (multiple-value-bind (second minute hour day month year)
      (decode-universal-time universal-time 0)
    (format nil "~4,'0D-~2,'0D-~2,'0DT~2,'0D:~2,'0D:~2,'0DZ"
            year month day hour minute second)))

(defun make-notebook (&key title authors abstract keywords (language :en) cells path
                        created-at updated-at (format-version *tome-format-version*)
                        (execution-count 0))
  (let* ((now (timestamp-string))
         (notebook (make-instance 'notebook
                                  :title (or title "Untitled Tome")
                                  :authors (or authors "")
                                  :abstract (or abstract "")
                                  :keywords (or keywords "")
                                  :language (normalize-language language)
                                  :format-version format-version
                                  :created-at (or created-at now)
                                  :updated-at (or updated-at now)
                                  :execution-count execution-count
                                  :path path)))
    (setf (notebook-cells notebook)
          (or cells
              (list (make-cell :id (new-cell-id notebook)
                               :type :markdown
                               :content "# Introduction

Write the paper text here.")
                    (make-cell :id (new-cell-id notebook)
                               :type :code
                               :content "(+ 1 2)"))))
    notebook))

(defun parse-cell-id (id)
  (ignore-errors
    (parse-integer (princ-to-string id) :junk-allowed t)))

(defun new-cell-id (notebook)
  (prog1 (notebook-next-cell-id notebook)
    (incf (notebook-next-cell-id notebook))))

(defun next-execution-count (notebook)
  (incf (notebook-execution-count notebook)))

(defun find-cell (notebook id)
  (let ((id (parse-cell-id id)))
    (when id
      (find id (notebook-cells notebook) :key #'cell-id :test #'=))))

(defun add-cell (notebook &key (type :code) (content "") tags after-id before-id)
  (let ((cell (make-cell :id (new-cell-id notebook)
                         :type type
                         :content content
                         :tags tags)))
    (cond
      (before-id
       (let ((before-id (parse-cell-id before-id))
             (inserted-p nil))
         (setf (notebook-cells notebook)
               (loop for existing in (notebook-cells notebook)
                     when (and before-id (= (cell-id existing) before-id))
                       collect cell
                       and do (setf inserted-p t)
                     collect existing))
         (unless inserted-p
           (setf (notebook-cells notebook)
                 (append (notebook-cells notebook) (list cell))))))
      (after-id
       (let ((after-id (parse-cell-id after-id))
             (inserted-p nil))
         (setf (notebook-cells notebook)
               (loop for existing in (notebook-cells notebook)
                     collect existing
                     when (and after-id (= (cell-id existing) after-id))
                       collect cell
                       and do (setf inserted-p t)))
         (unless inserted-p
           (setf (notebook-cells notebook)
                 (append (notebook-cells notebook) (list cell))))))
      (t
       (setf (notebook-cells notebook)
             (append (notebook-cells notebook) (list cell)))))
    cell))

(defun cell-copy-data (cell)
  `(:type ,(cell-type cell)
    :content ,(cell-content cell)
    :tags ,(cell-tags cell)))

(defun paste-cell (notebook cell-data &key after-id before-id)
  (when cell-data
    (add-cell notebook
              :type (getf cell-data :type :code)
              :content (getf cell-data :content "")
              :tags (getf cell-data :tags)
              :after-id after-id
              :before-id before-id)))

(defun duplicate-cell (notebook id)
  (let ((source (find-cell notebook id)))
    (when source
      (add-cell notebook
                :type (cell-type source)
                :content (cell-content source)
                :tags (cell-tags source)
                :after-id (cell-id source)))))

(defun update-cell (cell &key type content tags)
  (when type
    (setf (cell-type cell) (normalize-cell-type type)))
  (when content
    (setf (cell-content cell) content))
  (when tags
    (setf (cell-tags cell) (parse-cell-tags tags)))
  cell)

(defun mark-cell-output (cell status output &optional error execution-count)
  (setf (cell-status cell) status
        (cell-output cell) (or output "")
        (cell-error-message cell) error)
  (when execution-count
    (setf (cell-execution-count cell) execution-count))
  cell)

(defun clear-cell-output (cell)
  (setf (cell-execution-count cell) nil)
  (mark-cell-output cell :idle "" nil))

(defun clear-notebook-outputs (notebook)
  (dolist (cell (notebook-cells notebook) notebook)
    (clear-cell-output cell)))

(defun set-notebook-outputs-hidden (notebook hidden-p)
  (dolist (cell (notebook-cells notebook) notebook)
    (setf (cell-output-hidden-p cell) hidden-p)))

(defun delete-cell (notebook id)
  (let ((id (parse-cell-id id)))
    (when id
      (setf (notebook-cells notebook)
            (remove id (notebook-cells notebook) :key #'cell-id :test #'=))
      (when (null (notebook-cells notebook))
        (add-cell notebook :type :code))))
  notebook)

(defun move-cell (notebook id direction)
  (let* ((id (parse-cell-id id))
         (cells (coerce (notebook-cells notebook) 'vector))
         (index (and id (position id cells :key #'cell-id :test #'=))))
    (when (and id index)
      (let ((target (ecase direction
                      (:up (max 0 (1- index)))
                      (:down (min (1- (length cells)) (1+ index))))))
        (rotatef (aref cells index) (aref cells target))
        (setf (notebook-cells notebook) (coerce cells 'list)))))
  notebook)

(defun cell->form (cell)
  `(:id ,(cell-id cell)
    :type ,(cell-type cell)
    :language "common-lisp"
    :content ,(cell-content cell)
    :tags ,(cell-tags cell)
    :output ,(cell-output cell)
    :error ,(cell-error-message cell)
    :status ,(cell-status cell)
    :execution-count ,(cell-execution-count cell)
    :output-hidden-p ,(cell-output-hidden-p cell)))

(defun notebook-metadata-form (notebook)
  `(:title ,(notebook-title notebook)
    :authors ,(notebook-authors notebook)
    :abstract ,(notebook-abstract notebook)
    :keywords ,(notebook-keywords notebook)
    :language ,(notebook-language notebook)
    :created-at ,(notebook-created-at notebook)
    :updated-at ,(notebook-updated-at notebook)))

(defun notebook->form (notebook)
  `(:page
    :format-version ,*tome-format-version*
    :application (:name "Tome" :implementation "SBCL")
    :metadata ,(notebook-metadata-form notebook)
    :execution (:package "TOME-USER" :language "common-lisp")
    :execution-count ,(notebook-execution-count notebook)
    :next-cell-id ,(notebook-next-cell-id notebook)
    :cells ,(mapcar #'cell->form (notebook-cells notebook))))

(defun form->cell (form)
  (make-cell :id (getf form :id)
             :type (getf form :type :code)
             :content (getf form :content "")
             :tags (getf form :tags)
             :output (getf form :output "")
             :error (getf form :error)
             :status (getf form :status :idle)
             :execution-count (getf form :execution-count)
             :output-hidden-p (getf form :output-hidden-p)))

(defun old-notebook-form-p (form)
  (and (consp form) (keywordp (first form)) (getf form :version)))

(defun legacy-tomebook-form-p (form)
  (and (consp form) (eq (first form) :tomebook)))

(defun tome-form-p (form)
  (and (consp form) (eq (first form) :tome)))

(defun page-form-p (form)
  (and (consp form) (eq (first form) :page)))

(defun pages-form-p (form)
  (and (consp form) (eq (first form) :pages)))

(defun make-notebook-from-fields
    (&key title authors abstract keywords language cells next-cell-id path
       created-at updated-at format-version execution-count)
  (let* ((cells (mapcar #'form->cell cells))
         (max-execution-count (loop for cell in cells
                                    maximize (or (cell-execution-count cell) 0)))
         (notebook (make-notebook :title title
                                  :authors authors
                                  :abstract abstract
                                  :keywords keywords
                                  :language (or language :en)
                                  :cells cells
                                  :path path
                                  :created-at created-at
                                  :updated-at updated-at
                                  :format-version (or format-version 1)
                                  :execution-count (or execution-count
                                                       max-execution-count
                                                       0))))
    (setf (notebook-next-cell-id notebook)
          (or next-cell-id
              (1+ (loop for cell in (notebook-cells notebook)
                        maximize (cell-id cell) into max-id
                        finally (return (or max-id 0))))))
    (when (null (notebook-cells notebook))
      (add-cell notebook :type :code))
    notebook))

(defun old-form->notebook (form &optional path)
  (make-notebook-from-fields :title (getf form :title)
                             :language (getf form :language :en)
                             :cells (getf form :cells)
                             :next-cell-id (getf form :next-cell-id)
                             :path path
                             :format-version 1))

(defun structured-form->notebook (form &optional path)
  (let* ((payload (rest form))
         (metadata (getf payload :metadata)))
    (make-notebook-from-fields :title (getf metadata :title)
                               :authors (getf metadata :authors)
                               :abstract (getf metadata :abstract)
                               :keywords (getf metadata :keywords)
                               :language (getf metadata :language :en)
                               :cells (getf payload :cells)
                               :next-cell-id (getf payload :next-cell-id)
                               :path path
                               :created-at (getf metadata :created-at)
                               :updated-at (getf metadata :updated-at)
                               :format-version (getf payload :format-version)
                               :execution-count (getf payload :execution-count))))

(defun form->notebook (form &optional path)
  (cond
    ((page-form-p form) (structured-form->notebook form path))
    ((tome-form-p form) (structured-form->notebook form path))
    ((pages-form-p form) (structured-form->notebook form path))
    ((legacy-tomebook-form-p form) (structured-form->notebook form path))
    ((old-notebook-form-p form) (old-form->notebook form path))
    (t (error "Unsupported Tome file format."))))

(defun save-notebook (notebook &optional path)
  (let ((target (or path (notebook-path notebook) *default-notebook-file*)))
    (setf (notebook-format-version notebook) *tome-format-version*
          (notebook-updated-at notebook) (timestamp-string))
    (ensure-directories-exist target)
    (with-open-file (stream target
                            :direction :output
                            :if-exists :supersede
                            :if-does-not-exist :create
                            :external-format :utf-8)
      (let ((*print-pretty* t)
            (*print-readably* t))
        (write (notebook->form notebook) :stream stream)
        (terpri stream)))
    (setf (notebook-path notebook) target)
    target))

(defun load-notebook (path)
  (when (blank-string-p (princ-to-string path))
    (error "Page path cannot be empty."))
  (with-open-file (stream path :direction :input :external-format :utf-8)
    (let ((*read-eval* nil))
      (form->notebook (read stream) path))))
