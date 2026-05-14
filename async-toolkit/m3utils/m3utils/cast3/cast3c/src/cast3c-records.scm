;; cast3c-records.scm — Record and enum type compilation for cast3c
;;
;; Phase E: Compile CHP-3 record types to packed Word.T values with
;; shift+mask field access, and enum types to integer constants.
;;
;; Record types like:
;;   rtype_fields = structure(op : opfield; rs : regidx; ...)
;; compile to packed Word.T values.  Field access is Word.Extract;
;; field assignment is mask+shift+or.
;;
;; Enum types like:
;;   opcode_enum = {OP_SPECIAL, OP_REGIMM, OP_J, ...}
;; with a `represents` encoding compile to integer constants.
;;
;; April 15, 2026 — Agent D

            (inner-name (cond
                         ((string? inner) (string->symbol inner))
                         ((symbol? inner) inner)
                         ((and (pair? inner) (memq (car inner) '(id named-type)))
                          (let ((n (cadr inner)))
                            n))
                         (else #f)))
            (enum-entry (if inner-name
                            (assoc inner-name *cast3c-enum-types*)
                            #f))
            (enc-name (if (and (pair? encoding)
                               (eq? (car encoding) 'encoding-named))
                          (cadr encoding) #f)))
       (if (not enum-entry)
           ;; No named entry: compute width from inline enum + encoding
           (let ((count (if (and (pair? inner) (eq? (car inner) 'enum-type))
                            (length (cdr inner))
                            0)))
             (cond
              ((and (equal? enc-name "onehot") (> count 0)) count)
              ((and (or (equal? enc-name "ord") (equal? enc-name "gray"))
                    (> count 0))
               (cast3c-ceiling-log2 count))
              ((pair? inner) (cast3c-resolve-type-width inner))
              (else (error "cast3c: unresolved represents-type in cast3c-resolve-type-width: " ty))))
           (let* ((values (cdr enum-entry))
                  (count  (length values)))
             (cond
              ((equal? enc-name "onehot") count)
              ((or (equal? enc-name "ord") (equal? enc-name "gray"))
               (cast3c-ceiling-log2 count))
              (else
               (let ((max-val (apply max (map cdr values))))
                 (cast3c-ceiling-log2 (+ max-val 1)))))))))

    ;; Array type: element_width * length.
    ;; Handles both new format (array-type (subrange-type lo hi) elem)
    ;; and old format (array-type lo hi elem).
    ((eq? (car ty) 'array-type)
     (let* ((bounds (array-type-bounds ty))
            (lo-node (car bounds))
            (hi-node (cadr bounds))
            (elem    (caddr bounds))
            (lo lo-node)
            (hi hi-node)
            (elem-width (cast3c-resolve-type-width elem)))
       (if (and (number? lo) (number? hi) (number? elem-width))
           (* elem-width (+ 1 (- hi lo)))
           #f)))

    (else (error "cast3c-resolve-type-width: unhandled type expression" ty))))


              ;; base-type should be (enum-type "V1" "V2" ...) or
              ;; (named-type "EnumName")
              (let ((values
                     (cond
                       ((and (pair? base-type) (eq? (car base-type) 'enum-type))
                        (cdr base-type))
                       ((and (pair? base-type)
                             (memq (car base-type) '(named-type id)))
                        ;; Look up the enum in the registry
                        (let* ((raw-name (cadr base-type))
                               (name (if (string? raw-name) (string->symbol raw-name) raw-name))
                               (existing (assoc name *cast3c-enum-types*)))
                          (if existing
                              (map car (cdr existing))
                              (begin
                                (display (string-append
                                          "cast3c-records: warning — represents references "
                                          "unknown enum '" (symbol->string name) "'"))
                                (newline)
                                '()))))
                       (else '())))
                    (encoding
                     (cond
                       ((and (pair? enc-node)
                             (eq? (car enc-node) 'encoding-named))
                        (let ((enc-name (if (symbol? (cadr enc-node))
                                            (symbol->string (cadr enc-node))
                                            (cadr enc-node))))
                          (cond
                            ((equal? enc-name "ord") 'ord)
                            ((equal? enc-name "onehot") 'onehot)
                            ((equal? enc-name "gray") 'gray)
                            (else 'ord))))
                       ((and (pair? enc-node)
                             (eq? (car enc-node) 'encoding-explicit))
                        ;; Explicit: (encoding-explicit ("V1" 0) ("V2" 5) ...)
                        ;; Keys may be qualified ("T.V1") — strip the prefix
                        ;; so the value-map uses bare names for lookup.
                        ;; Keys may be strings or symbols.
                        (map (lambda (pair)
                               (let* ((raw-key (car pair))
                                      (key-str (if (symbol? raw-key) (symbol->string raw-key) raw-key))
                                      (bare-key
                                       (let ((dot (cast3c-string-rindex key-str)))
                                         (if dot
                                             (substring key-str (+ dot 1)
                                                        (string-length key-str))
                                             key-str))))
                                 (cons bare-key (cadr pair))))
                             (cdr enc-node)))
                       (else 'ord))))
                (if (not (null? values))
                    (begin
                      (cast3c-register-enum-type! name values encoding)
                      (cast3c-register-type-width! name
                        (cast3c-enum-width name))))))))))
     type-defs)))



;; Check if a value name is a known enum constant (across all enums).
;; Returns (enum-name . integer-value) or #f.
(define (cast3c-lookup-enum-constant value-name)
  (let ((vn (if (string? value-name) (string->symbol value-name) value-name)))
    (let loop ((enums *cast3c-enum-types*))
      (if (null? enums)
          #f
          (let* ((entry (car enums))
                 (enum-name (car entry))
                 (val-entry (assoc vn (cdr entry))))
            (if val-entry
                (cons enum-name (cdr val-entry))
                (loop (cdr enums))))))))


