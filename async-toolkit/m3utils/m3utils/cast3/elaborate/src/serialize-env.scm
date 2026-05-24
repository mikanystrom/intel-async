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
        ((integer-type? ty)
         (let ((w (integer-type-width ty)))
           (if (number? w) w #f)))
        ((eq? (car ty) 'boolean) 1)
        ((record-type? ty) #f)
        ((eq? (car ty) 'process-type) #f)
        ((enum-type? ty)
         (let ((count (length (enum-type-vals ty))))
           (if (<= count 1) 1
               (let loop ((p 1) (k 0))
                 (if (>= p count) k
                     (loop (* p 2) (+ k 1)))))))
        (else #f)))

;; --- Binding serialization ---
;;
;; Dual-slot format per symbol-table-design.tex:
;;   (NAME type-def
;;     (source ELAB-TYPE)
;;     (cspc #f)                ;; filled by lowering pass
;;     (width W-OR-#f)
;;     (enum-info ...)          ;; optional, for enum types
;;     (record-fields ...))     ;; optional, for record types

;; Build ordinal enum-info for a plain (enum-type V1 V2 ...).
;; Returns ((V1 . 0) (V2 . 1) ...).
(define (enum-ordinal-alist vals)
  (let loop ((vs vals) (i 0) (acc '()))
    (if (null? vs) (reverse acc)
        (let ((v (car vs)))
          (loop (cdr vs) (+ i 1)
                (cons (cons v i)
                      acc))))))

;; Build enum-info for a represents-type with explicit encoding.
;; (represents-type (enum-type V1 V2 ...) (encoding-explicit (Q.V1 N1) ...))
;; Returns ((V1 . N1) (V2 . N2) ...) stripping the qualified prefix.
;; Keys are symbols (matching enum-ordinal-alist convention).
(define (represents-explicit-alist enum-vals enc-pairs)
  (map (lambda (ep)
         (let* ((qname (car ep))
                (member (encoding-pair-member-name qname))
                (bare (cond ((symbol? member) member)
                            ((string? member) (string->symbol member))
                            (else (if (symbol? qname) qname
                                      (string->symbol qname))))))
           (cons bare (cadr ep))))
       enc-pairs))

;; Compute record field layout: ((fname offset width type) ...).
;; Offsets are MSB-first packed (FCSP convention).
(define (compute-record-layout fields)
  (let loop ((fs fields) (offset 0) (acc '()))
    (if (null? fs) (reverse acc)
        (let* ((f (car fs))
               (fname (field-name f))
               (ftype (field-type f))
               (w (or (elab-type-width-simple ftype) 0)))
          (loop (cdr fs) (+ offset w)
                (cons (list fname offset w ftype) acc))))))

;; Serialize one env binding (name . value) → binding sexp or #f.
;; Type-def bindings use dual source/cspc slots with optional
;; enum-info and record-fields extensions.
(define *serialize-bindings* '())  ;; current frame's bindings for type resolution

;; Resolve (id NAME) to the actual type definition from current bindings.
;; Used to look up the inner enum of a represents-type like (represents-type (id ch) ...).
(define (serialize-resolve-type-ref ty-ref)
  (if (and (pair? ty-ref) (id? ty-ref))
      (let* ((ref-name (id-name ty-ref))
             (entry (assoc ref-name *serialize-bindings*)))
        (if (and entry (pair? (cdr entry))
                 (memq (car (cdr entry)) '(type-def type-opaque)))
            (get-type-def-type (cdr entry))
            ty-ref))
      ty-ref))

(define (serialize-one-binding pair)
  (let ((name (car pair))
        (val (cdr pair)))
    (cond
      ;; type-def or type-opaque
      ((and (pair? val) (memq (car val) '(type-def type-opaque)))
       (let* ((ty (get-type-def-type val))
              (width (elab-type-width-simple ty))
              (base `(,name type-def
                       (source ,ty)
                       (cspc #f)
                       (width ,width))))
         (cond
           ;; Enum type: add enum-info
           ((enum-type? ty)
            (let ((vals (enum-type-vals ty)))
              (append base
                      (list (list 'enum-info
                                  (enum-ordinal-alist vals) 'ord)))))
           ;; Represents type with onehot encoding: add enum-info
           ((and (represents-type? ty)
                 (let ((inner (serialize-resolve-type-ref (represents-type-abs ty))))
                   (enum-type? inner))
                 (pair? (represents-type-encoding ty))
                 (eq? (car (represents-type-encoding ty)) 'encoding-named)
                 (eq? (cadr (represents-type-encoding ty)) 'onehot))
            (let* ((inner-enum (serialize-resolve-type-ref (represents-type-abs ty)))
                   (vals (enum-type-vals inner-enum))
                   (alist (let loop ((vs vals) (i 0) (acc '()))
                            (if (null? vs) (reverse acc)
                                (loop (cdr vs) (+ i 1)
                                      (cons (cons (car vs) (expt 2 i)) acc)))))
                   (enc-width (length vals)))
              (append (list name 'type-def
                            (list 'source ty)
                            (list 'cspc #f)
                            (list 'width enc-width))
                      (list (list 'enum-info alist 'onehot)))))
           ;; Represents type with explicit encoding: add enum-info
           ((and (represents-type? ty)
                 (let ((inner (serialize-resolve-type-ref (represents-type-abs ty))))
                   (enum-type? inner))
                 (encoding-explicit? (represents-type-encoding ty)))
            (let* ((inner-enum (serialize-resolve-type-ref (represents-type-abs ty)))
                   (enc-clause (represents-type-encoding ty))
                   (enc-pairs (encoding-explicit-pairs enc-clause))
                   (alist (represents-explicit-alist (enum-type-vals inner-enum) enc-pairs))
                   (enc-width (elab-encoding-width alist)))
              (append (list name 'type-def
                            (list 'source ty)
                            (list 'cspc #f)
                            (list 'width enc-width))
                      (list (list 'enum-info alist 'explicit)))))
           ;; Record type: add record-fields
           ((record-type? ty)
            (let* ((fields (filter field? (record-type-fields ty)))
                   (layout (compute-record-layout fields))
                   (total (if (null? layout) 0
                              (let ((last-f (car (reverse layout))))
                                (+ (cadr last-f) (caddr last-f))))))
              (append (list name 'type-def
                            (list 'source ty)
                            (list 'cspc #f)
                            (list 'width total))
                      (list (list 'record-fields layout)))))
           ;; Plain type (integer, boolean, etc.)
           (else base))))

      ;; const-def: → (NAME const-def value)
      ((and (const-def? val)
            (> (length val) 2))
       (let ((v (const-def-expr val)))
         (if (or (number? v) (boolean? v) (string? v))
             (list name 'const-def v)
             #f)))

      ;; Skip everything else (func-def, generic, etc.)
      (else #f))))

;; Bit width for represents-type explicit encoding.
(define (elab-encoding-width alist)
  (if (null? alist) 1
      (let ((max-val (apply max (map cdr alist))))
        (if (<= max-val 1) 1
            (let loop ((p 1) (k 0))
              (if (> p max-val) k
                  (loop (* p 2) (+ k 1))))))))

;; --- Frame serialization ---

;; Serialize one env frame.  Returns the frame id.
;; name: optional scope name (string or #f).
(define (serialize-env! env parent-id name)
  (let* ((id (fresh-frame-id!))
         (raw-bindings (env-bindings env))
         (_set-bindings (set! *serialize-bindings* raw-bindings))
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
