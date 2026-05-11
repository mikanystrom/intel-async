; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0
;
; cast3c-symtab.scm — Hierarchical symbol table accessors
;
; The elaborator serializes its env chain into a (symbol-table ...)
; s-expression with numbered frames and parent links.  This file
; provides accessors for querying the serialized table.
;
; Format:
;   (symbol-table
;     (scope-map ("ModName" . 0) ("ProcName" . 1) ...)
;     (frame 0 #f                ;; id parent-id bindings...
;       (type-def word (integer #f #f 32 ()) 32)
;       (const-def BIAS 127)
;       (import MipsTypes 3))
;     (frame 1 0                 ;; child of frame 0
;       (type-def local_t (integer #f #f 4 ()) 4))
;     ...)

;; --- State ---

;; Vector: frame-id → frame sexp.  #f when not loaded.
(define *symtab-frames* #f)

;; Alist: ((name . frame-id) ...).  Maps module/process/procedure
;; names to their scope frame id.
(define *symtab-scope-map* '())

;; --- Loading ---

;; Load a serialized (symbol-table ...) s-expression.
;; Builds the frames vector and scope-map.
(define (symtab-load! stbl)
  (if (and (pair? stbl) (eq? (car stbl) 'symbol-table))
      (let* ((entries (cdr stbl))
             (smap (if (and (pair? (car entries))
                            (eq? (car (car entries)) 'scope-map))
                       (cdr (car entries))
                       '()))
             (frames (filter (lambda (e)
                               (and (pair? e) (eq? (car e) 'frame)))
                             entries))
             (max-id (if (null? frames) -1
                         (apply max (map cadr frames))))
             (vec (make-vector (+ max-id 1) #f)))
        (for-each (lambda (f) (vector-set! vec (cadr f) f)) frames)
        (set! *symtab-frames* vec)
        (set! *symtab-scope-map* smap))))

;; --- Frame accessors ---

;; (frame ID PARENT-ID binding ...)
(define (frame-id f)        (cadr f))
(define (frame-parent-id f) (caddr f))
(define (frame-bindings f)  (cdddr f))

;; --- Lookup ---

;; Walk parent chain looking for a binding with the given name.
;; Returns the binding (name kind ...) or #f if not found.
;; Also follows import references: if name matches an imported
;; interface, returns that import binding.
(define (symtab-lookup name scope-id)
  (if (or (not scope-id) (not *symtab-frames*)) #f
      (let ((frame (vector-ref *symtab-frames* scope-id)))
        (if (not frame) #f
            (let ((found (assoc name (frame-bindings frame))))
              (if found found
                  (symtab-lookup name (frame-parent-id frame))))))))

;; Qualified lookup: name.member across an import boundary.
;; First finds the import binding for intf-name, then looks
;; up member-name in that interface's frame.
(define (symtab-lookup-qualified intf-name member-name scope-id)
  (let ((imp (symtab-lookup intf-name scope-id)))
    (if (and imp (eq? (cadr imp) 'import))
        (let ((ir-frame-id (caddr imp)))
          (symtab-lookup member-name ir-frame-id))
        #f)))

;; Get frame-id for a named module/process/procedure.
(define (symtab-scope-for name)
  (let ((e (assoc name *symtab-scope-map*)))
    (if e (cdr e) #f)))

;; --- Typed accessors ---
;; Bindings have format (NAME KIND ...).  Each accessor checks KIND
;; and returns the relevant data or #f.

;; (NAME type-def elab-type width)
(define (symtab-type-def name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def) (caddr e))))

(define (symtab-type-width name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def) (cadddr e))))

;; (NAME const-def value)
(define (symtab-const-value name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'const-def) (caddr e))))
