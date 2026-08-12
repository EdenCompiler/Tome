(in-package #:tome.analysis)

(defun heading-from-line (line)
  (let ((level 0)
        (length (length line)))
    (loop while (and (< level length)
                     (char= (char line level) #\#))
          do (incf level))
    (when (and (plusp level)
               (<= level 6)
               (< level length)
               (char= (char line level) #\Space))
      (let ((title (trim (subseq line (1+ level)))))
        (unless (blank-string-p title)
          (list :level level :title title))))))

(defun markdown-headings-for-cell (cell)
  (loop for line in (split-string (cell-content cell) #\Newline)
        for heading = (heading-from-line line)
        when heading
          collect (list :cell-id (cell-id cell)
                        :level (getf heading :level)
                        :title (getf heading :title))))

(defun notebook-headings (notebook)
  "Return a list of heading entries with :CELL-ID, :LEVEL, and :TITLE."
  (loop for cell in (notebook-cells notebook)
        append (case (cell-type cell)
                 (:section
                  (unless (blank-string-p (cell-content cell))
                    (list (list :cell-id (cell-id cell)
                                :level 2
                                :title (trim (cell-content cell))))))
                 (:markdown
                  (markdown-headings-for-cell cell))
                 (t nil))))

(defun word-char-p (char)
  (or (alphanumericp char)
      (char= char #\_)
      (char= char #\-)))

(defun word-count (text)
  (let ((count 0)
        (inside-word-p nil))
    (loop for char across (or text "")
          do (if (word-char-p char)
                 (unless inside-word-p
                   (incf count)
                   (setf inside-word-p t))
                 (setf inside-word-p nil)))
    count))

(defun count-cell-words (cell)
  (case (cell-type cell)
    ((:markdown :raw :section :bibliography) (word-count (cell-content cell)))
    (t 0)))

(defun notebook-statistics (notebook)
  "Return a plist with cell counts, writing counts, headings, and tags."
  (let ((cells (notebook-cells notebook))
        (tag-table (make-hash-table :test #'equalp)))
    (dolist (cell cells)
      (dolist (tag (cell-tags cell))
        (setf (gethash tag tag-table) t)))
    (list :cells (length cells)
          :code-cells (count :code cells :key #'cell-type)
          :markdown-cells (count :markdown cells :key #'cell-type)
          :raw-cells (count :raw cells :key #'cell-type)
          :media-cells (+ (count :image cells :key #'cell-type)
                          (count :plot cells :key #'cell-type))
          :word-count (loop for cell in cells sum (count-cell-words cell))
          :headings (length (notebook-headings notebook))
          :tags (hash-table-count tag-table))))

(defun tag-string (cell)
  (with-output-to-string (out)
    (loop for tag in (cell-tags cell)
          for first-p = t then nil
          do (progn
               (unless first-p
                 (write-char #\Space out))
               (write-string tag out)))))

(defun searchable-cell-text (cell)
  (format nil "~A~%~A~%~A~%~A"
          (cell-content cell)
          (cell-output cell)
          (or (cell-error-message cell) "")
          (tag-string cell)))

(defun first-nonblank-line (text)
  (or (loop for line in (split-string (or text "") #\Newline)
            for clean = (trim line)
            unless (blank-string-p clean)
              return clean)
      ""))

(defun compact-snippet (text start end)
  (let ((snippet (subseq text start end)))
    (with-output-to-string (out)
      (loop with space-p = nil
            for char across snippet
            do (cond
                 ((member char '(#\Space #\Tab #\Newline #\Return))
                  (unless space-p
                    (write-char #\Space out)
                    (setf space-p t)))
                 (t
                  (write-char char out)
                  (setf space-p nil)))))))

(defun search-snippet (query text)
  (let ((match (search query text :test #'char-equal)))
    (if match
        (let* ((start (max 0 (- match 36)))
               (end (min (length text) (+ match (length query) 72))))
          (compact-snippet text start end))
        (first-nonblank-line text))))

(defun search-notebook (notebook query)
  "Return matching cell entries for QUERY."
  (unless (blank-string-p query)
    (loop for cell in (notebook-cells notebook)
          for text = (searchable-cell-text cell)
          when (search query text :test #'char-equal)
            collect (list :cell-id (cell-id cell)
                          :type (cell-type cell)
                          :snippet (search-snippet query text)))))
