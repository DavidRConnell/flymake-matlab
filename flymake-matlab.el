;;; flymake-matlab.el --- Flymake backend for MATLAB -*- lexical-binding: t; -*-

;; Copyright (C) 2025 David R. Connell

;; Author: David R. Connell <david32@dcon.addy.io>
;; Created: December 14, 2025
;; Version: 0.1.0-alpha
;; URL: https://github.com/davidrconnell/flymake-matlab
;; Keywords: tools, languages, matlab
;; Package-Requires: ((emacs "26.1") (matlab-mode))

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
;; A Flymake backend for MATLAB that provides on-the-fly syntax checking.
;;
;; This package supports two methods of checking:
;; 1. 'mlint': Uses the standalone `mlint` executable provided by MATLAB.
;;    This does not depend on a running MATLAB process but is considered
;;    obsolete by MathWorks (although it seems to produce the same output as
;;    `codeIssues').
;;
;; 2. 'codeIssues': Uses the `codeIssues` function within a running MATLAB
;;    shell (via `matlab-shell`). This depends on an active `matlab-shell'
;;    process.

;;; Code:

(require 'flymake)

(require 'flymake-matlab-mlint)
(require 'flymake-matlab-codeissues)

(autoload 'matlab-shell-active-p "matlab-shell")

(defgroup flymake-matlab nil
  "Flymake backend for MATLAB."
  :prefix "flymake-matlab"
  :group 'flymake
  :group 'matlab
  :link '(url-link
	  :tag "GitHub"
	  "https://github.com/davidrconnell/flymake-matlab"))

(defcustom flymake-matlab-max-complexity 9
  "The max McCabe complexity allowed before giving a warning.

Add CABE to `flymake-matlab-mlint-suppress' to ignore."
  :group 'flymake-matlab
  :type 'integer)

(defcustom flymake-matlab-suppress '()
  "List of mlint IDs to suppress.

For example '(\"AGROW\", \"NCOMMA\") will stop warnings about preallocation and
using commas."
  :group 'flymake-matlab
  :type '(repeat string))


(defcustom flymake-matlab-backend 'auto
  "The analyzer to use.

Can use either `mlint' or `codeissues' for checking.
`codeissues' requires a running MATLAB process. If set to Auto, will use the
`codeissues' backend if there is a running process or fallback to `mlint'."
  :group 'flymake-matlab
  :type '(choice (const :tag "Auto" 'auto)
		 (const :tag "mlint" 'mlint)
		 (const :tag "codeIssues" 'codeissues)))

(defun flymake-matlab--mccabe-level (desc)
  "Get the McCabe complexity number from the McCabe issue description DESC."
  (string-match (rx (group (+ digit)) ".") desc)
  (string-to-number (match-string 1 desc)))

(defun flymake-matlab--suppress-p (id desc)
  "Decide whether an issue with check ID and DESC should be suppressed.

Set `flymake-matlab-suppress' to add IDs to ignore and
`flymake-matlab-max-complexity' to set the maximum complexity acceptable before
warning."
  (or (member id flymake-matlab-suppress)
      (and (string= id "CABE")
	   (<= (flymake-matlab--mccabe-level desc)
	       flymake-matlab-max-complexity))))

(defun flymake-matlab--make-diagnostic (buff line col severity desc id)
  "Make flymake-diagnostics from parts."
  (unless (flymake-matlab--suppress-p id desc)
    (with-current-buffer buff
      (let ((region (flymake-diag-region buff line col)))
	(flymake-make-diagnostic buff (car region) (cdr region)
				 severity (format "%s (%s)" desc id))))))

(defun flymake-matlab-backend-dispatcher (report-fn &rest _args)
  "Run a check based on the configured backend to use."
  (let* ((backend (if (or (eq flymake-matlab-backend 'codeissues)
			  (and (eq flymake-matlab-backend 'auto)
			       (matlab-shell-active-p)))
		      #'flymake-matlab-codeissues--backend
		    #'flymake-matlab-mlint--backend)))

    (funcall backend report-fn
	     (lambda (issues)
	       (remq nil
		     (mapcar (lambda (ls)
			       (apply #'flymake-matlab--make-diagnostic ls))
			     issues))))))

;;;###autoload
(defun flymake-matlab-setup ()
  "Set up `flymake' to use the `flymake-matlab' backend."
  (add-hook 'flymake-diagnostic-functions
	    #'flymake-matlab-backend-dispatcher nil t))

(provide 'flymake-matlab)
;;; flymake-matlab.el ends here
