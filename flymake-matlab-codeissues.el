;;; flymake-matlab-codeissues.el --- A flymake backend for MATLAB's codeIssues -*- lexical-binding: t; -*-
;;
;; Copyright (C) 2024 David R. Connell
;;
;; Author: David R. Connell <david32@dcon.addy.io>
;; Created: July 17, 2024

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or
;; modify it under the terms of the GNU General Public License as
;; published by the Free Software Foundation; either version 3, or (at
;; your option) any later version.

;; This program is distributed in the hope that it will be useful, but
;; WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
;; General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program; see the file COPYING.  If not, write to
;; the Free Software Foundation, Inc., 59 Temple Place - Suite 330,
;; Boston, MA 02111-1307, USA.

;;; Commentary:
;; creates a flymake backend for MATLAB's code analyzer codeIssues.
;; Requires a running MATLAB process.

;;; Code:

(require 'flymake)
(require 'json)
(require 'matlab-shell)

(defun flymake-matlab-codeissues--severity (level)
  "Convert a LEVEL string to a flymake type."
  (cond ((string= level "info") :note)
	((string= level "warning") :warning)
	(t :error)))

(defun flymake-matlab-codeissues--issue-parts (issue)
  "Parse a codeIssues ISSUE object into relevant parts.

To work with `flymake-matlab--make-diagnostics'."
  (list (get-file-buffer (gethash "FullFilename" issue))
	(gethash "LineStart" issue)
	(gethash "ColumnStart" issue)
	(flymake-matlab-codeissues--severity (gethash "Severity" issue))
	(gethash "Description" issue)
	(gethash "CheckID" issue)))

(defun flymake-matlab-codeissues--backend (report-fn diagnostics-fn)
  "Flymake backend for MATLAB's codeIssues code analyzer."
  (when (and (matlab-shell-active-p) (json-available-p))
    (let ((issues
	   (json-parse-string
	    (matlab-shell-collect-command-output
	     (format "disp(jsonencode(codeIssues('%s').Issues))"
		     (buffer-file-name)))
	    :array-type 'list)))
      (funcall report-fn
	       (funcall diagnostics-fn
			(mapcar #'flymake-matlab-codeissues--issue-parts
				issues))))))

(provide 'flymake-matlab-codeissues)
;;; flymake-matlab-codeissues.el ends here
