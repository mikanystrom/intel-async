;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; node-reveal.scm — Reveal nodes (type and process reveals)
;;
;; Node types defined here:
;;   reveal         — type or process reveal
;;   reveal-partial — partial reveal (subtype claim)
;;   reveal-method  — method reveal
;;
;; Layout:
;;   (reveal NAME BODY)
;;     NAME — string: the type name being revealed
;;     BODY — sexp: type expression or (process ...) body
;;
;;   (reveal-partial NAME SUPER-TYPE)
;;   (reveal-partial NAME SUPER-TYPE PORT-MAP)
;;     NAME      — string: the type name being revealed
;;     SUPER-TYPE — sexp: the supertype expression
;;     PORT-MAP  — sexp (optional): port mapping
;;
;;   (reveal-method NAME BODY)
;;     NAME — string: the method name being revealed
;;     BODY — sexp: the method body
;;
;; Invariants:
;;   - NAME is always a string
;;   - BODY is a sexp (type expression or (process ...) form)
;;   - SUPER-TYPE is a resolved type sexp
;;   - PORT-MAP, when present, is a sexp
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; Predicates
;; ===================================================================

(define (reveal? x)
  (and (pair? x) (eq? (car x) 'reveal)))

(define (reveal-partial? x)
  (and (pair? x) (eq? (car x) 'reveal-partial)))

(define (reveal-method? x)
  (and (pair? x) (eq? (car x) 'reveal-method)))

;; ===================================================================
;; Constructors
;; ===================================================================

(define (make-reveal name body)
  (list 'reveal name body))

(define (make-reveal-partial name super-type . opt-port-map)
  (if (null? opt-port-map)
      (list 'reveal-partial name super-type)
      (list 'reveal-partial name super-type (car opt-port-map))))

(define (make-reveal-method name body)
  (list 'reveal-method name body))

;; ===================================================================
;; Validators
;; ===================================================================

;; (reveal-valid? x) — #t if x is a well-formed reveal node.
;; Checks tag, field count, and field types.
(define (reveal-valid? x)
  (and (pair? x)
       (eq? (car x) 'reveal)
       (= (length x) 3)
       (string? (cadr x))       ;; NAME must be string
       (pair? (caddr x))))      ;; BODY must be a non-empty sexp

;; (reveal-partial-valid? x) — #t if x is a well-formed reveal-partial.
(define (reveal-partial-valid? x)
  (and (pair? x)
       (eq? (car x) 'reveal-partial)
       (or (= (length x) 3)     ;; without port-map
           (= (length x) 4))    ;; with port-map
       (string? (cadr x))       ;; NAME must be string
       (pair? (caddr x))))      ;; SUPER-TYPE must be a non-empty sexp

;; (reveal-method-valid? x) — #t if x is a well-formed reveal-method.
(define (reveal-method-valid? x)
  (and (pair? x)
       (eq? (car x) 'reveal-method)
       (= (length x) 3)
       (string? (cadr x))       ;; NAME must be string
       (pair? (caddr x))))      ;; BODY must be a non-empty sexp

;; ===================================================================
;; Checked accessors (type-dispatching)
;; ===================================================================

;; These check that the node is of the expected type before accessing.
;; Return the field value, or call error if the node is wrong type.

;; --- reveal ---

(define (reveal-name node)
  (if (not (reveal? node))
      (error "reveal-name: not a reveal" node)
      (cadr node)))

(define (reveal-body node)
  (if (not (reveal? node))
      (error "reveal-body: not a reveal" node)
      (caddr node)))

;; --- reveal-partial ---

(define (reveal-partial-name node)
  (if (not (reveal-partial? node))
      (error "reveal-partial-name: not a reveal-partial" node)
      (cadr node)))

(define (reveal-partial-super-type node)
  (if (not (reveal-partial? node))
      (error "reveal-partial-super-type: not a reveal-partial" node)
      (caddr node)))

(define (reveal-partial-has-port-map? node)
  (if (not (reveal-partial? node))
      (error "reveal-partial-has-port-map?: not a reveal-partial" node)
      (= (length node) 4)))

(define (reveal-partial-port-map node)
  (if (not (reveal-partial? node))
      (error "reveal-partial-port-map: not a reveal-partial" node)
      (if (< (length node) 4)
          (error "reveal-partial-port-map: no port-map present" node)
          (cadddr node))))

;; --- reveal-method ---

(define (reveal-method-name node)
  (if (not (reveal-method? node))
      (error "reveal-method-name: not a reveal-method" node)
      (cadr node)))

(define (reveal-method-body node)
  (if (not (reveal-method? node))
      (error "reveal-method-body: not a reveal-method" node)
      (caddr node)))
