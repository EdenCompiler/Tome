(in-package #:tome.dialogs)

(defun ensure-page-extension (path)
  (let ((pathname (merge-pathnames path)))
    (if (pathname-type pathname)
        pathname
        (make-pathname :type "page" :defaults pathname))))

(defun output-path (value)
  (let ((trimmed (trim value)))
    (unless (blank-string-p trimmed)
      (ensure-page-extension trimmed))))

(defun run-command-for-path (command)
  (handler-case
      (output-path (uiop:run-program command
                                     :output :string
                                     :error-output nil
                                     :ignore-error-status t))
    (error () nil)))

(defun run-first-command-for-path (commands)
  (loop for command in commands
        for path = (run-command-for-path command)
        when path
          return path))

(defun powershell-quote (value)
  (with-output-to-string (out)
    (write-char #\' out)
    (loop for char across (princ-to-string (or value ""))
          do (if (char= char #\')
                 (write-string "''" out)
                 (write-char char out)))
    (write-char #\' out)))

(defun windows-dialog-mode-setup (mode)
  (ecase mode
    (:open "$d.CheckFileExists = $true;")
    (:save "$d.OverwritePrompt = $true;")))

(defun windows-dialog-script (mode default-path)
  (let* ((class (ecase mode
                  (:open "OpenFileDialog")
                  (:save "SaveFileDialog")))
         (default (powershell-quote (namestring (ensure-page-extension default-path))))
         (title (powershell-quote (ecase mode
                                    (:open "Open Tome Page")
                                    (:save "Save Tome Page")))))
    (format nil "try { Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.Application]::EnableVisualStyles(); $d = New-Object System.Windows.Forms.~A; $d.Filter = 'Tome pages (*.page)|*.page|Legacy Tome files (*.tome)|*.tome|All files (*.*)|*.*'; $d.Title = ~A; $d.DefaultExt = 'page'; $d.AddExtension = $true; $d.RestoreDirectory = $true; ~A $d.FileName = [System.IO.Path]::GetFileName(~A); $dir = [System.IO.Path]::GetDirectoryName(~A); if ($dir -and [System.IO.Directory]::Exists($dir)) { $d.InitialDirectory = $dir }; $owner = New-Object System.Windows.Forms.Form; $owner.TopMost = $true; $owner.ShowInTaskbar = $false; $owner.StartPosition = 'Manual'; $owner.Width = 1; $owner.Height = 1; $owner.Left = -32000; $owner.Top = -32000; $owner.Show(); $owner.Activate(); $result = $d.ShowDialog($owner); $owner.Dispose(); if ($result -eq [System.Windows.Forms.DialogResult]::OK) { [Console]::WriteLine($d.FileName) } } catch { [Console]::Error.WriteLine($_.Exception.Message); exit 2 }"
            class
            title
            (windows-dialog-mode-setup mode)
            default
            default)))

(defun windows-dialog-commands (mode default-path)
  (let ((script (windows-dialog-script mode default-path)))
    (append
     (loop for powershell in '("powershell.exe" "powershell")
           collect (list powershell
                         "-NoProfile"
                         "-STA"
                         "-ExecutionPolicy"
                         "Bypass"
                         "-Command"
                         script))
     (loop for powershell in '("pwsh.exe" "pwsh")
           collect (list powershell
                         "-NoProfile"
                         "-Command"
                         script)))))

(defun windows-page-path (mode default-path)
  (run-first-command-for-path (windows-dialog-commands mode default-path)))

(defun zenity-page-path (mode default-path)
  (run-command-for-path
   (append (list "zenity"
                 "--file-selection"
                 "--filename"
                 (namestring (ensure-page-extension default-path))
                 "--file-filter"
                 "Tome pages | *.page"
                 "--file-filter"
                 "Legacy Tome files | *.tome")
           (when (eq mode :save)
             (list "--save" "--confirm-overwrite")))))

(defun kdialog-page-path (mode default-path)
  (run-command-for-path
   (case mode
     (:open
      (list "kdialog"
            "--getopenfilename"
            (namestring (ensure-page-extension default-path))
            "*.page *.tome|Tome pages"))
     (:save
      (list "kdialog"
            "--getsavefilename"
            (namestring (ensure-page-extension default-path))
            "*.page|Tome pages")))))

(defun linux-page-path (mode default-path)
  (or (zenity-page-path mode default-path)
      (kdialog-page-path mode default-path)))

(defun choose-page-path (mode &key default-path)
  "Return a pathname selected by the native file picker.

MODE is :OPEN or :SAVE. The second value is :OK, :CANCELED, or :UNAVAILABLE.
The picker is implemented with PowerShell/.NET on Windows and zenity/kdialog on
Linux. It returns NIL on canceled or unavailable dialogs so the HTTP route can
redirect without keeping a stale path.
"
  (let* ((default-path (or default-path #P"untitled.page"))
         (path (cond
                 ((uiop:os-windows-p)
                  (windows-page-path mode default-path))
                 ((uiop:os-unix-p)
                  (linux-page-path mode default-path))
                 (t nil))))
    (if path
        (values path :ok)
        (values nil (if (or (uiop:os-windows-p) (uiop:os-unix-p))
                        :canceled
                        :unavailable)))))
