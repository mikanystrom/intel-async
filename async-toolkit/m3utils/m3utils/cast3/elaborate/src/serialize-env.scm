; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0
;
; serialize-env.scm — Serialize elaborator env to symbol-table sexp
;
; After elaboration, the env chain contains type definitions,
; constants, interface records, and scope hierarchy.  This file
; serializes that into a portable (symbol-table ...) s-expression
; that downstream tools can query without re-running elaboration.
;
; Depends on: env.scm, cast3-accessors.scm

;; --- Serialization state ---

;; Counter for assigning unique frame ids.
(define *next-frame-id* 0)

;; Accumulator for serialized (frame ...) sexps (reverse order).
(define *serialized-frames* '())

;; Accumulator for ((name . frame-id) ...) scope map entries.
(define *serialized-scope-map* '())

;; --- Helpers ---

(define (fresh-frame-id!)
  (let ((id *next-frame-id*))
    (set! *next-frame-id* (+ id 1))
    id))

;; Compute bit width from an elaborator-format type expression.
;; Returns integer or #f for unbounded/unknown.
(define (elab-type-width-simple ty)
  (cond ((not (pair? ty)) #f)
        ((eq? (car ty) 'integer)
         (let ((w (cadddr ty)))
           (if (number? w) w #f)))
        ((eq? (car ty) 'boolean) 1)
        ((eq? (car ty) 'record-type) #f)
        ((eq? (car ty) 'process-type) #f)
        ((eq? (car ty) 'enum-type)
         (let ((count (length (cdr ty))))
           (if (<= count 1) 1
               (let loop ((p 1) (k 0))
                 (if (>= p count) k
                     (loop (* p 2) (+ k 1)))))))
        (else #f)))

;; --- Binding serialization ---

;; Serialize one env binding (name . value) → binding sexp or #f.
;; Only emits type-def, const-def, and import bindings.
;; Type values are stored in elaborator format (not cspc format)
;; because convert-type-to-csp depends on registries that are not
;; yet populated at serialization time.  Downstream consumers
;; convert on access.
(define (serialize-one-binding pair)
  (let ((name (car pair))
        (val (cdr pair)))
    (cond
      ;; type-def: → (NAME type-def elab-type width)
      ((and (pair? val) (eq? (car val) 'type-def))
       (let* ((ty (get-type-def-type val))
              (width (elab-type-width-simple ty)))
         (list name 'type-def ty width)))

      ;; type-opaque: same shape
      ((and (pair? val) (eq? (car val) 'type-opaque))
       (let* ((ty (get-type-def-type val))
              (width (elab-type-width-simple ty)))
         (list name 'type-def ty width)))

      ;; const-def: → (NAME const-def value)
      ((and (pair? val) (eq? (car val) 'const-def)
            (> (length val) 2))
       (let ((v (caddr val)))
         (if (or (number? v) (boolean? v) (string? v))
             (list name 'const-def v)
             #f)))

      ;; Skip everything else (func-def, generic, etc.)
      (else #f))))

;; --- Frame serialization ---

;; Serialize one env frame.  Returns the frame id.
;; name: optional scope name (string or #f).
(define (serialize-env! env parent-id name)
  (let* ((id (fresh-frame-id!))
         (raw-bindings (env-bindings env))
         (bindings (let loop ((bs raw-bindings) (acc '()))
                     (if (null? bs) (reverse acc)
                         (let ((s (serialize-one-binding (car bs))))
                           (loop (cdr bs)
                                 (if s (cons s acc) acc))))))
         ;; Serialize import references: (import local-name frame-id)
         ;; We serialize each imported interface as a child frame,
         ;; then reference it by id.
         (import-bindings
          (let loop ((imps (env-imports env)) (acc '()))
            (if (null? imps) (reverse acc)
                (let* ((imp (car imps))
                       (local-name (car imp))
                       (ir (cdr imp)))
                  (if (interface-record? ir)
                      (let ((ir-id (serialize-interface-record!
                                    ir id)))
                        (loop (cdr imps)
                              (cons (list local-name 'import ir-id)
                                    acc)))
                      (loop (cdr imps) acc)))))))
    ;; Build and store the frame
    (set! *serialized-frames*
          (cons `(frame ,id ,parent-id ,@bindings ,@import-bindings)
                *serialized-frames*))
    ;; Register in scope map if named
    (if name
        (set! *serialized-scope-map*
              (cons (cons name id) *serialized-scope-map*)))
    id))

;; Serialize an interface-record as a child frame.
;; Returns the frame id.
(define (serialize-interface-record! ir parent-id)
  (let* ((id (fresh-frame-id!))
         (ir-name (interface-record-name ir))
         (ir-bindings (interface-record-bindings ir))
         (bindings
          (let loop ((bs ir-bindings) (acc '()))
            (if (null? bs) (reverse acc)
                (let ((s (serialize-one-binding (car bs))))
                  (loop (cdr bs) (if s (cons s acc) acc)))))))
    (set! *serialized-frames*
          (cons `(frame ,id ,parent-id ,@bindings)
                *serialized-frames*))
    id))

;; --- Top-level entry point ---

;; Reset serialization state, serialize the given env and any
;; module envs, return the complete (symbol-table ...) s-expression.
;; module-envs is an alist ((name . env) ...) from *elab-module-envs*.
(define (serialize-symbol-table env name)
  (set! *next-frame-id* 0)
  (set! *serialized-frames* '())
  (set! *serialized-scope-map* '())
  ;; Serialize the global env as the root frame
  (let ((root-id (serialize-env! env #f name)))
    ;; Serialize each module env as a child of the root
    (for-each
     (lambda (me)
       (serialize-env! (cdr me) root-id (car me)))
     *elab-module-envs*))
  `(symbol-table
    (scope-map ,@*serialized-scope-map*)
    ,@(reverse *serialized-frames*)))
