;;; flymake-matlab-mlint.el --- flymake mlint backend -*- lexical-binding: t; -*-

;; Copyright (C) 2025 David R. Connell

;; Author: David R. Connell <david32@dcon.addy.io>
;; Created: December 14, 2025

;; SPDX-License-Identifier: GPL-3.0-or-later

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
;; A mlint backend for flymake.

;;; Code:

(require 'flymake)

(defcustom flymake-matlab-mlint-program "mlint"
  "The mlint executable to use."
  :group 'flymake-matlab
  :type 'string)

(defconst flymake-matlab-mlint--note-issues
  '("NCOMMA" "MXFND" "AGROW" "ISMT" "FNDSB" "EFIND" "HIST" "NOSEMI")
  "Check IDs to mark as notes. Based off codeIssues.

There are likely more IDs that have not been classified. Please report any you
find.")

(defconst flymake-matlab-mlint--warn-issues
  '("INUSD" "NASGU" "ASGLU" "CABE" "SZARLOG" "FNDEF")
  "Check IDs to mark as warnings. Based off codeIssues.

There are likely more IDs that have not been classified. Please report any you
find.")

(defun flymake-matlab-mlint--issue-severity (id)
  "Check the severity of an issue ID."
  (cond ((member id flymake-matlab-mlint--note-issues) :note)
	((member id flymake-matlab-mlint--warn-issues) :warning)
	(t :error)))

(defvar flymake-matlab-mlint--flags '("-id" "-cyc"))

(defvar flymake-matlab-mlint--re
  (rx bol "L " (group (+ digit)) (? "-" (+ digit)) " " ; Line
      "(C " (group (+ digit)) (? "-" (+ digit)) "): " ; Column
      (group (+ upper)) ": " ; ID
      (group (* any) eol))) ; Description

(defun flymake-matlab-mlint--parse-issues (buff)
  "Name the RegEx matches and prepare for use by Flymake."
  (let ((issues '()))
    (while (search-forward-regexp flymake-matlab-mlint--re nil t)
      (let* ((line (match-string 1))
	     (col (match-string 2))
	     (id (match-string 3))
	     (desc (match-string 4)))
	(push (list buff (string-to-number line) (string-to-number col)
		    (flymake-matlab-mlint--issue-severity id) desc id)
	      issues)))
    issues))

(defun flymake-matlab-mlint--backend (report-fn diagnostics-fn)
  "Flymake backend for MATLAB's mlint code linter."
  (let ((filename (buffer-file-name)))
    (unless filename (error "Buffer must be saved to a file to run mlint"))

    (make-process
     :name "flymake-matlab-mlint"
     :noquery t
     :connection-type 'pipe
     :buffer (generate-new-buffer "*flymake-matlab-mlint*")
     :command `(,flymake-matlab-mlint-program
		,@flymake-matlab-mlint--flags
		,filename)
     :sentinel (lambda (proc _event)
		 (let ((issues '())
		       (source (current-buffer)))
		   (when (eq (process-status proc) 'exit)
		     (unwind-protect
			 (with-current-buffer (process-buffer proc)
			   (goto-char (point-min))
			   (setq issues
				 (flymake-matlab-mlint--parse-issues source))))
		     (kill-buffer (process-buffer proc))
		     (funcall report-fn (funcall diagnostics-fn issues))))))))

(provide 'flymake-matlab-mlint)
;;; flymake-matlab-mlint.el ends here
