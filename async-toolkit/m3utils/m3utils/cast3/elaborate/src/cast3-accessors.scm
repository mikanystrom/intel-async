; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; cast3-accessors.scm --- canonical node accessors for CAST-3 / CHP-3
;;
;; Shared by: elaborate.scm, elab-const.scm, elab-resolve.scm,
;;            elab-typecheck.scm, and (Phase 2) interp.scm.
;;
;; These accessors define the API for structured S-expression nodes
;; emitted by the parser and elaborator.  See coding-practices.tex:
;; all node access MUST go through accessor functions, not bare
;; car/cdr on known structures.
;;
;; Node format follows contracts/sexp-schema.md.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Generic node accessors
;; ===================================================================

;; (node-tag x) — tag symbol of any tagged S-expression node.
;; (node-tag '(assign lhs rhs)) => 'assign
(define (node-tag x) (car x))

;; Alias: sexp-tag (used in elab-resolve.scm).
(define (sexp-tag node) (car node))

;; Generic positional accessors for tagged nodes:
;;   (node-arg1 '(tag A B C)) = A
;;   (node-arg2 '(tag A B C)) = B
;;   (node-arg3 '(tag A B C)) = C
;;   (node-arg4 '(tag A B C D)) = D
(define (node-arg1 n) (cadr n))
(define (node-arg2 n) (caddr n))
(define (node-arg3 n) (cadddr n))
(define (node-arg4 n) (car (cddddr n)))

;; (node-children n) — everything after tag.
(define (node-children n) (cdr n))

;; (node-rest3 n) — everything after position 3: (tag a b c REST...)
(define (node-rest3 n) (cdddr n))


;; ===================================================================
;; Type predicates
;; ===================================================================

(define (const-def? x)
  (and (pair? x) (eq? (car x) 'const-def)))

(define (type-def? x)
  (and (pair? x) (eq? (car x) 'type-def)))

(define (func-def? x)
  (and (pair? x) (eq? (car x) 'func-def)))

(define (module-node? x)
  (and (pair? x) (eq? (car x) 'module)))

(define (id? x)
  (and (pair? x) (eq? (car x) 'id)))

(define (formals-node? x)
  (and (pair? x) (eq? (car x) 'formals)))

(define (generic-node? x)
  (and (pair? x) (memq (car x) '(generic-interface generic-module))))

(define (type-opaque? x)
  (and (pair? x) (eq? (car x) 'type-opaque)))

(define (encoding-explicit? x)
  (and (pair? x) (eq? (car x) 'encoding-explicit)))

(define (represents-type? x)
  (and (pair? x) (eq? (car x) 'represents-type)))


;; ===================================================================
;; Field accessors — node structure shown in comment
;; ===================================================================

;; id: (id NAME)
(define (get-id-name x) (cadr x))

;; Binary operator: (OP LHS RHS)
(define (get-binop-lhs x) (cadr x))
(define (get-binop-rhs x) (caddr x))

;; Unary operator: (OP ARG)
(define (get-unop-arg x) (cadr x))

;; member-access: (member-access BASE FIELD)
(define (get-member-access-base x) (cadr x))
(define (get-member-access-field x) (caddr x))

;; const-def: (const-def NAME EXPR)
(define (get-const-def-name x) (cadr x))
(define (get-const-def-expr x) (caddr x))

;; type-def: (type-def NAME TYPE)
(define (get-type-def-name x) (cadr x))
(define (get-type-def-type x) (caddr x))

;; qualified: (qualified INTF MEMBER)
(define (get-qualified-intf x) (cadr x))
(define (get-qualified-member x) (caddr x))

;; inst-qualified: (inst-qualified INTF ACTUALS MEMBER)
(define (get-inst-qualified-intf x) (cadr x))
(define (get-inst-qualified-actuals x) (caddr x))
(define (get-inst-qualified-member x) (cadddr x))

;; instantiated: (instantiated INTF ACTUALS)
(define (get-instantiated-intf x) (cadr x))
(define (get-instantiated-actuals x) (caddr x))

;; func-def: (func-def NAME FORMALS RET BODY)
(define (get-func-def-formals x) (caddr x))

;; formals: (formals FORMAL...)
(define (get-formals-list x) (cdr x))

;; apply: (apply PROC ARGS...)
(define (get-apply-proc x) (cadr x))
(define (get-apply-actuals x) (cddr x))

;; bits: (bits EXPR HI LO)
(define (get-bits-expr x) (cadr x))
(define (get-bits-hi x) (caddr x))
(define (get-bits-lo x) (cadddr x))

;; val: (val N TYPE)
(define (get-val-n x) (cadr x))
(define (get-val-type x) (caddr x))

;; named-arg: (named-arg NAME VAL)
(define (get-named-arg-val x) (caddr x))

;; enum-val: (enum-val TYPE INT)
(define (get-enum-val-value x) (caddr x))

;; enum-type: (enum-type VAL...)
(define (get-enum-type-vals x) (cdr x))

;; encoding-explicit: (encoding-explicit PAIR...)
(define (get-encoding-explicit-pairs x) (cdr x))

;; represents-type: (represents-type BASE ENCODING)
(define (get-represents-encoding x) (caddr x))

;; assign: (assign LHS RHS)
(define (get-assign-lhs x) (cadr x))
(define (get-assign-rhs x) (caddr x))

;; type-def / type-opaque / const-def generic: (tag "Name" body)
(define (get-def-name d) (cadr d))
(define (get-def-body d) (caddr d))

;; range: (range LO HI)
(define (get-range-lo r) (cadr r))
(define (get-range-hi r) (caddr r))
