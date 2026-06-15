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

;; cddddr — (cdr (cdddr x)), used by node-arg4 and elsewhere.
(define (cddddr x) (cdr (cdddr x)))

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
;; Each PAIR is (NAME VALUE) where NAME is either:
;;   - a symbol (unqualified: red)
;;   - a list (qualified: (color red))
(define (get-encoding-explicit-pairs x) (cdr x))

;; Extract the bare member name from an encoding-pair name.
;; Handles both old format (dotted symbol color.red) and new
;; format (structured list (color red)).
(define (encoding-pair-member-name qname)
  (cond
   ((and (pair? qname) (pair? (cdr qname)))
    ;; New structured: (enum-name value-name) → value-name
    (cadr qname))
   ((symbol? qname)
    ;; May be a dotted symbol or a bare name
    (let* ((s (symbol->string qname))
           (len (string-length s))
           (dot (let scan ((i (- len 1)))
                  (cond ((< i 0) #f)
                        ((char=? (string-ref s i) #\.) i)
                        (else (scan (- i 1)))))))
      (if dot (string->symbol (substring s (+ dot 1) len))
          qname)))
   (else qname)))

;; represents-type: (represents-type BASE ENCODING)
(define (get-represents-encoding x) (caddr x))

;; assign: (assign LHS RHS)
(define (get-assign-lhs x) (cadr x))
(define (get-assign-rhs x) (caddr x))

;; type-def / type-opaque / const-def generic: (tag "Name" body)
(define (get-def-name d) (cadr d))
(define (get-def-body d) (caddr d))

;; range: bare pair (LO HI) used in guard/do contexts
(define (get-range-lo r) (cadr r))
(define (get-range-hi r) (caddr r))

;; range: tagged (range LO HI) used in loop contexts
(define (get-range-expr-lo r) (cadr r))
(define (get-range-expr-hi r) (caddr r))


;; ===================================================================
;; Expression accessors (shared with interpreter)
;; ===================================================================

;; apply: (apply CALLEE ARGS...)
(define (get-apply-callee x) (cadr x))
(define (get-apply-args x) (cddr x))

;; cond-expr: (cond-expr COND THEN ELSE)
(define (get-cond-expr-cond x) (cadr x))
(define (get-cond-expr-then x) (caddr x))
(define (get-cond-expr-else x) (cadddr x))

;; qualified: (qualified MODULE NAME) — expression context
(define (get-qualified-module x) (cadr x))
(define (get-qualified-name x) (caddr x))

;; array-access: (array-access BASE INDEX)
(define (array-access-base x) (cadr x))
(define (array-access-index x) (caddr x))
(define get-array-access-base array-access-base)
(define get-array-access-index array-access-index)

;; array-slice: (array-slice BASE LO HI)
(define (get-array-slice-base x) (cadr x))
(define (get-array-slice-lo x) (caddr x))
(define (get-array-slice-hi x) (cadddr x))

;; reduce: (loop-expression VAR COUNT OP BODY)
(define (get-reduce-var x) (cadr x))
(define (get-reduce-count x) (caddr x))
(define (get-reduce-body x) (car (cddddr x)))

;; probe: (probe PORT)
(define (get-probe-port x) (cadr x))

;; nondet: (nondet TYPE)
(define (get-nondet-type x) (cadr x))

;; post-inc/post-dec: (post-inc LVALUE) or (post-dec LVALUE)
(define (get-post-op-lvalue x) (cadr x))

;; typed operation: (first TYPE) or (last TYPE) etc.
(define (get-typed-op-expr x) (cadr x))
(define (get-typed-op-type x) (caddr x))

;; enum-val literal: (enum-val ENUM-TYPE VALUE)
(define (get-enum-lit-name x) (cadr x))
(define (get-enum-lit-type x) (caddr x))

;; set-literal: (set-literal TYPE ELEM...)
(define (get-set-lit-elems x) (cddr x))

;; record-constructor: (record-constructor TYPE FIELD-INIT...)
(define (get-record-constructor-items x) (cddr x))
(define (get-record-constructor-positional-type x) (cadr x))

;; field-init: (field-init NAME EXPR)
(define (get-field-init-name x) (cadr x))
(define (get-field-init-expr x) (caddr x))


;; call-qualified: (call-qualified MODULE PROC ARGS...)
(define (get-call-qualified-module x) (cadr x))
(define (get-call-qualified-proc x) (caddr x))
(define (get-call-qualified-args x) (cdddr x))

;; array-constructor: (array-constructor TYPE ELEM...)
(define (get-array-constructor-elems x) (cddr x))


;; ===================================================================
;; Type accessors (shared with interpreter)
;; ===================================================================

;; integer type: (integer CONST? SIGNED? WIDTH RANGES)
(define (get-integer-type-signed x) (caddr x))
(define (get-integer-type-width x) (cadddr x))
(define (get-integer-type-ranges x) (car (cddddr x)))

;; named-type: (named-type NAME)
(define (get-named-type-name x) (cadr x))

;; record-type: (record-type FIELD...)
(define (get-record-type-fields x) (cdr x))

;; field: (field NAME TYPE)
(define (get-field-name x) (cadr x))
(define (get-field-type x) (caddr x))

;; enum-type: (enum-type VAL...) — same as get-enum-type-vals
(define (get-enum-type-values x) (cdr x))

;; array-type: (array-type INDEX-TYPE ELEM-TYPE)
(define (get-array-type-index x) (cadr x))
(define (get-array-type-elem x) (caddr x))

;; Type constructors with one parameter:
;;   (nat-sugar-type expr), (bits-type expr), etc.
;; (get-type-param ty) = (cadr ty) for (tag PARAM)
(define (get-type-param ty) (cadr ty))

;; Range types: (nat-type lo hi), (int-type lo hi)
(define (get-range-type-lo ty) (cadr ty))
(define (get-range-type-hi ty) (caddr ty))

;; Named/ident/id value: (named-type name), (ident "name"), (id sym)
(define (get-named-value node) (cadr node))

;; Aliases used by cast3c-topology.scm
(define (get-record-type-items ty) (cdr ty))
(define (get-field-type-expr f) (caddr f))
(define (get-enum-values ty) (cdr ty))

;; represents-type: (represents-type INNER ENCODING)
(define (get-represents-inner ty) (cadr ty))


;; ===================================================================
;; Statement accessors (shared with interpreter)
;; ===================================================================

;; send: (send PORT VAL)
(define (get-send-port x) (cadr x))
(define (get-send-val x) (caddr x))

;; recv: (recv PORT VAR)
(define (get-recv-port x) (cadr x))
(define (get-recv-var x) (caddr x))

;; var-decl: (var-decl NAME TYPE) or (var1 (decl1 (id NAME) TYPE INIT))
(define (get-var-decl-name x) (cadr x))
(define (get-var-decl-type x) (caddr x))

;; var-decl-init: (var-decl-init NAME TYPE EXPR)
(define (get-var-decl-init-expr x) (cadddr x))

;; loop: (do BODY) or (loop BODY)
(define (get-loop-body-stmt x) (cadr x))

;; elab-loop: (elab-loop VAR COUNT BODY) or (sequential-loop VAR RANGE BODY)
(define (get-elab-loop-var x) (cadr x))
(define (get-elab-loop-count x) (caddr x))
(define (get-elab-loop-body x) (cadddr x))

;; counted-loop: (counted-loop STMTS...)
(define (get-counted-loop-stmts x) (cdr x))

;; guard pair: (EXPR BODY) — bare pair
(define (get-guard-expr x) (car x))
(define (get-guard-body x) (cadr x))

;; reveal method: (reveal-method NAME BODY)
(define (get-reveal-method-name x) (cadr x))
(define (get-reveal-method-body x) (caddr x))

;; proc-def / func-def: (func-def NAME ...)
(define (get-proc-def-name x) (cadr x))
(define (get-func-def-name x) (cadr x))
(define (get-func-def-body x) (car (cddddr x)))
