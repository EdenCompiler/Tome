(in-package #:tome.http)

(defstruct request
  method
  path
  query
  params
  headers
  body)

(defstruct http-response
  status
  headers
  body)

(defvar *server-socket* nil)
(defvar *server-thread* nil)
(defvar *server-running-p* nil)

(defun status-reason (status)
  (case status
    (200 "OK")
    (303 "See Other")
    (400 "Bad Request")
    (401 "Unauthorized")
    (404 "Not Found")
    (500 "Internal Server Error")
    (t "OK")))

(defun response (status content-type body &optional headers)
  (make-http-response :status status
                      :headers (acons "Content-Type" content-type headers)
                      :body body))

(defun html-response (body)
  (response 200 "text/html; charset=utf-8" body))

(defun css-response (body)
  (response 200 "text/css; charset=utf-8" body))

(defun plain-response (body &optional (status 200))
  (response status "text/plain; charset=utf-8" body))

(defun typed-response (body content-type &optional (status 200) headers)
  (response status content-type body headers))

(defun redirect-response (location)
  (make-http-response :status 303
                      :headers `(("Location" . ,location)
                                 ("Content-Type" . "text/plain; charset=utf-8"))
                      :body "See Other"))

(defun not-found-response (&optional (body "Not found."))
  (plain-response body 404))

(defun bad-request-response (&optional (body "Bad request."))
  (plain-response body 400))

(defun string-octets (string)
  (sb-ext:string-to-octets string :external-format :utf-8))

(defun octets-string (octets &key (start 0) end)
  (sb-ext:octets-to-string octets :external-format :utf-8 :start start :end end))

(defun write-ascii-line (stream line)
  (write-sequence (string-octets line) stream)
  (write-byte 13 stream)
  (write-byte 10 stream))

(defun send-response (stream response)
  (let* ((body (or (http-response-body response) ""))
         (body-octets (string-octets body))
         (headers (http-response-headers response)))
    (write-ascii-line stream
                      (format nil "HTTP/1.1 ~D ~A"
                              (http-response-status response)
                              (status-reason (http-response-status response))))
    (dolist (header headers)
      (write-ascii-line stream (format nil "~A: ~A" (car header) (cdr header))))
    (write-ascii-line stream (format nil "Content-Length: ~D" (length body-octets)))
    (write-ascii-line stream "Connection: close")
    (write-ascii-line stream "")
    (write-sequence body-octets stream)
    (finish-output stream)))

(defun read-http-line (stream)
  (let ((buffer (make-array 128
                            :element-type 'character
                            :adjustable t
                            :fill-pointer 0))
        (saw-byte-p nil))
    (loop for byte = (read-byte stream nil nil)
          while byte
          do (setf saw-byte-p t)
             (cond
               ((= byte 10) (return))
               ((= byte 13))
               (t (vector-push-extend (code-char byte) buffer))))
    (when (or saw-byte-p (plusp (length buffer)))
      (coerce buffer 'string))))

(defun header-value (headers name)
  (cdr (assoc (string-downcase name) headers :test #'string=)))

(defun parse-request-line (line)
  (let ((pieces (remove "" (tome.util:split-string line #\Space) :test #'string=)))
    (unless (>= (length pieces) 2)
      (error "Malformed HTTP request line."))
    (values (first pieces) (second pieces))))

(defun parse-target (target)
  (let ((position (position #\? target)))
    (if position
        (values (subseq target 0 position) (subseq target (1+ position)))
        (values target ""))))

(defun hex-value (char)
  (digit-char-p char 16))

(defun url-decode (encoded)
  (let ((octets (make-array 64
                            :element-type '(unsigned-byte 8)
                            :adjustable t
                            :fill-pointer 0)))
    (loop for index from 0 below (length encoded)
          for char = (char encoded index)
          do (cond
               ((char= char #\+)
                (vector-push-extend 32 octets))
               ((and (char= char #\%)
                     (< (+ index 2) (length encoded))
                     (hex-value (char encoded (1+ index)))
                     (hex-value (char encoded (+ index 2))))
                (vector-push-extend
                 (+ (* 16 (hex-value (char encoded (1+ index))))
                    (hex-value (char encoded (+ index 2))))
                 octets)
                (incf index 2))
               (t
                (let ((char-octets (string-octets (string char))))
                  (loop for octet across char-octets
                        do (vector-push-extend octet octets))))))
    (octets-string octets)))

(defun safe-url-octet-p (octet)
  (or (<= (char-code #\A) octet (char-code #\Z))
      (<= (char-code #\a) octet (char-code #\z))
      (<= (char-code #\0) octet (char-code #\9))
      (member octet (mapcar #'char-code '(#\- #\_ #\. #\~)))))

(defun url-encode (string)
  (with-output-to-string (out)
    (loop for octet across (string-octets (or string ""))
          do (if (safe-url-octet-p octet)
                 (write-char (code-char octet) out)
                 (format out "%~2,'0X" octet)))))

(defun parse-form (encoded)
  (when encoded
    (loop for pair in (tome.util:split-string encoded #\&)
          unless (string= pair "")
            collect (let* ((position (position #\= pair))
                           (raw-name (if position (subseq pair 0 position) pair))
                           (raw-value (if position (subseq pair (1+ position)) "")))
                      (cons (url-decode raw-name) (url-decode raw-value))))))

(defun parse-headers (stream)
  (loop for line = (read-http-line stream)
        until (or (null line) (string= line ""))
        collect (let ((position (position #\: line)))
                  (if position
                      (cons (string-downcase (subseq line 0 position))
                            (tome.util:trim (subseq line (1+ position))))
                      (cons (string-downcase line) "")))))

(defun read-request-body (stream headers)
  (let* ((length-text (header-value headers "content-length"))
         (length (and length-text
                      (parse-integer length-text :junk-allowed t))))
    (if (and length (plusp length))
        (let ((octets (make-array length :element-type '(unsigned-byte 8))))
          (read-sequence octets stream)
          (octets-string octets))
        "")))

(defun parse-request (stream)
  (let ((line (read-http-line stream)))
    (when line
      (multiple-value-bind (method target) (parse-request-line line)
        (multiple-value-bind (path query-string) (parse-target target)
          (let* ((headers (parse-headers stream))
                 (body (read-request-body stream headers))
                 (content-type (or (header-value headers "content-type") ""))
                 (query (parse-form query-string))
                 (params (if (search "application/x-www-form-urlencoded" content-type
                                     :test #'char-equal)
                             (parse-form body)
                             nil)))
            (make-request :method method
                          :path path
                          :query query
                          :params params
                          :headers headers
                          :body body)))))))

(defun param (request name &optional default)
  (or (cdr (assoc name (request-params request) :test #'string=))
      default))

(defun query-param (request name &optional default)
  (or (cdr (assoc name (request-query request) :test #'string=))
      default))

(defun html-escape (value)
  (with-output-to-string (out)
    (loop for char across (princ-to-string (or value ""))
          do (case char
               (#\< (write-string "&lt;" out))
               (#\> (write-string "&gt;" out))
               (#\& (write-string "&amp;" out))
               (#\" (write-string "&quot;" out))
               (#\' (write-string "&#39;" out))
               (t (write-char char out))))))

(defun ipv4-address (host)
  (let ((host (or host "127.0.0.1")))
    (cond
      ((string-equal host "localhost")
       #(127 0 0 1))
      (t
       (let ((pieces (tome.util:split-string host #\.)))
         (unless (= (length pieces) 4)
           (error "Host must be an IPv4 address or localhost: ~A" host))
         (coerce
          (mapcar (lambda (piece)
                    (let ((octet (parse-integer piece :junk-allowed nil)))
                      (unless (<= 0 octet 255)
                        (error "IPv4 octet is out of range in host: ~A" host))
                      octet))
                  pieces)
          'vector))))))

(defun handle-client (client handler)
  (unwind-protect
       (let ((stream (sb-bsd-sockets:socket-make-stream
                      client
                      :input t
                      :output t
                      :element-type '(unsigned-byte 8)
                      :buffering :none)))
         (handler-case
             (let ((request (parse-request stream)))
               (when request
                 (send-response stream (funcall handler request))))
           (error (condition)
             (send-response stream
                            (plain-response
                             (format nil "Internal server error: ~A" condition)
                             500)))))
    (ignore-errors (sb-bsd-sockets:socket-close client))))

(defun server-loop (socket handler)
  (loop while *server-running-p*
        do (handler-case
               (multiple-value-bind (client address port)
                   (sb-bsd-sockets:socket-accept socket)
                 (declare (ignore address port))
                 (sb-thread:make-thread
                  (lambda ()
                    (handle-client client handler))
                  :name "tome-http-client"))
             (error (condition)
               (when *server-running-p*
                 (format *error-output* "~&Tome HTTP error: ~A~%" condition))))))

(defun start-http-server (handler &key (host "127.0.0.1") (port 4242))
  (stop-http-server)
  (let ((socket (make-instance 'sb-bsd-sockets:inet-socket
                               :type :stream
                               :protocol :tcp)))
    (setf (sb-bsd-sockets:sockopt-reuse-address socket) t)
    (sb-bsd-sockets:socket-bind socket (ipv4-address host) port)
    (sb-bsd-sockets:socket-listen socket 16)
    (setf *server-socket* socket
          *server-running-p* t
          *server-thread*
          (sb-thread:make-thread (lambda () (server-loop socket handler))
                                 :name "tome-http-server"))
    (values host port)))

(defun stop-http-server ()
  (when *server-running-p*
    (setf *server-running-p* nil)
    (when *server-socket*
      (ignore-errors (sb-bsd-sockets:socket-close *server-socket*)))
    (when *server-thread*
      (ignore-errors (sb-thread:join-thread *server-thread* :timeout 0.2))))
  (setf *server-socket* nil
        *server-thread* nil)
  t)
