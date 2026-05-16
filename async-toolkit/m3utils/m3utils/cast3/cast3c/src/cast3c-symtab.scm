; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0
;
; cast3c-symtab.scm — Hierarchical symbol table accessors
;
; The elaborator serializes its env chain into a (symbol-table ...)
; s-expression with numbered frames and parent links.  This file
; provides accessors for querying the serialized table.
;
; Format (see symbol-table-design.tex):
;   (symbol-table
;     (scope-map ("ModName" . 0) ("ProcName" . 1) ...)
;     (frame 0 #f                ;; id parent-id bindings...
;       (word type-def (source (integer ...)) (cspc #f) (width 32))
;       (opcode type-def (source (enum-type ...)) (cspc #f) (width 2)
;         (enum-info ((Red . 0) ...) ord))
;       (rtype type-def (source (record-type ...)) (cspc #f) (width 32)
;         (record-fields ((op 0 6 ...) ...)))
;       (BIAS const-def 127)
;       (MipsTypes import 3))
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
            ;; Binding names may be strings or symbols; normalize to try both.
            (let* ((str-name (cond ((string? name) name)
                                   ((symbol? name) (symbol->string name))
                                   (else #f)))
                   (sym-name (cond ((symbol? name) name)
                                   ((string? name) (string->symbol name))
                                   (else #f)))
                   (found (or (assoc name (frame-bindings frame))
                              (if str-name (assoc str-name (frame-bindings frame)) #f)
                              (if sym-name (assoc sym-name (frame-bindings frame)) #f))))
              (if found found
                  (if (frame-parent-id frame)
                      (symtab-lookup name (frame-parent-id frame))
                      ;; Reached the root — search ALL frames as last resort.
                      ;; This handles types from cross-module imports (e.g.,
                      ;; opcode_enum from MipsExecute's scope when compiling
                      ;; MipsSeq which inlines MipsExecute's procedures).
                      (symtab-lookup-all-frames name))))))))

;; Strict parent-chain lookup: does NOT fall back to all-frames search.
;; Use when you only want constants visible from the given scope's
;; lexical chain (e.g., constant substitution, where matching a
;; same-named binding from an unrelated scope would be wrong).
(define (symtab-lookup-strict name scope-id)
  (if (or (not scope-id) (not *symtab-frames*)) #f
      (let ((frame (vector-ref *symtab-frames* scope-id)))
        (if (not frame) #f
            (let* ((str-name (cond ((string? name) name)
                                    ((symbol? name) (symbol->string name))
                                    (else #f)))
                   (sym-name (cond ((symbol? name) name)
                                    ((string? name) (string->symbol name))
                                    (else #f)))
                   (found (or (assoc name (frame-bindings frame))
                              (if str-name (assoc str-name (frame-bindings frame)) #f)
                              (if sym-name (assoc sym-name (frame-bindings frame)) #f))))
              (if found found
                  (if (frame-parent-id frame)
                      (symtab-lookup-strict name (frame-parent-id frame))
                      #f)))))))

;; Const value via strict lookup (parent chain only, no all-frames fallback).
(define (symtab-const-value-strict name scope-id)
  (let ((e (symtab-lookup-strict name scope-id)))
    (and e (eq? (cadr e) 'const-def) (caddr e))))

;; Brute-force search through every frame in the symtab.
;; Used when the parent-chain walk fails (cross-module inlining).
(define (symtab-lookup-all-frames name)
  (if (not *symtab-frames*) #f
      (let* ((str-name (cond ((string? name) name)
                              ((symbol? name) (symbol->string name))
                              (else #f)))
             (sym-name (cond ((symbol? name) name)
                              ((string? name) (string->symbol name))
                              (else #f)))
             (n (vector-length *symtab-frames*)))
        (let loop ((i 0))
          (if (>= i n) #f
              (let ((frame (vector-ref *symtab-frames* i)))
                (if (not frame) (loop (+ i 1))
                    (let ((found (or (assoc name (frame-bindings frame))
                                     (if str-name (assoc str-name (frame-bindings frame)) #f)
                                     (if sym-name (assoc sym-name (frame-bindings frame)) #f))))
                      (if found found (loop (+ i 1)))))))))))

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
;;
;; Type bindings have dual-slot format:
;;   (NAME type-def (source ELAB-TYPE) (cspc TYPE-OR-#f) (width W)
;;         [(enum-info ALIST ENCODING)] [(record-fields LAYOUT)])
;;
;; Const bindings: (NAME const-def VALUE)
;; Import bindings: (NAME import FRAME-ID)

;; Helper: find a tagged slot in a type-def binding's extension list.
;; Binding is (NAME type-def (source ...) (cspc ...) (width ...) ...).
;; Slots start at index 2.
(define (symtab-binding-slot binding tag)
  (let loop ((rest (cddr binding)))
    (cond ((null? rest) #f)
          ((and (pair? (car rest)) (eq? (car (car rest)) tag))
           (car rest))
          (else (loop (cdr rest))))))

;; Source type (what the programmer wrote).
(define (symtab-source-type name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def)
         (let ((s (symtab-binding-slot e 'source)))
           (and s (cadr s))))))

;; Lowered cspc type (filled by lowering pass, #f until then).
(define (symtab-cspc-type name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def)
         (let ((s (symtab-binding-slot e 'cspc)))
           (and s (cadr s))))))

;; Bit width.
(define (symtab-type-width name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def)
         (let ((s (symtab-binding-slot e 'width)))
           (and s (cadr s))))))

;; Backward-compatible: returns the source type.
(define (symtab-type-def name scope-id)
  (symtab-source-type name scope-id))

;; Enum info: returns ((name . ord) ...) alist or #f.
(define (symtab-enum-info name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def)
         (let ((s (symtab-binding-slot e 'enum-info)))
           (and s (cadr s))))))

;; Enum encoding kind: 'ord or 'explicit or #f.
(define (symtab-enum-encoding name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def)
         (let ((s (symtab-binding-slot e 'enum-info)))
           (and s (caddr s))))))

;; Record field layout: ((fname offset width type) ...) or #f.
(define (symtab-record-fields name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'type-def)
         (let ((s (symtab-binding-slot e 'record-fields)))
           (and s (cadr s))))))

;; (NAME const-def value)
(define (symtab-const-value name scope-id)
  (let ((e (symtab-lookup name scope-id)))
    (and e (eq? (cadr e) 'const-def) (caddr e))))

;; --- Name mangling ---

;; Reverse-lookup the scope-map: given a frame-id, return the scope
;; name (string) or #f if the frame has no named scope.
(define (symtab-scope-name-for-frame fid)
  (let loop ((entries *symtab-scope-map*))
    (cond ((null? entries) #f)
          ((equal? (cdr (car entries)) fid) (car (car entries)))
          (else (loop (cdr entries))))))

;; Build a mangled type name by walking the scope chain.
;; Module-level types keep their declared name.
;; Process/procedure-level types prefix with scope names.
(define (mangle-type-name name frame-id)
  (let* ((name-str (cond ((string? name) name)
                         ((symbol? name) (symbol->string name))
                         (else (stringify name))))
         (frame (and *symtab-frames* (vector-ref *symtab-frames* frame-id)))
         (parent-id (and frame (frame-parent-id frame))))
    ;; If this is the root frame (no parent), it's module-level — no prefix.
    (if (not parent-id)
        name-str
        ;; Walk up collecting scope names for the prefix.
        (let collect ((fid frame-id) (parts '()))
          (let* ((f (vector-ref *symtab-frames* fid))
                 (pid (frame-parent-id f))
                 (scope-name (symtab-scope-name-for-frame fid)))
            (if (not pid)
                ;; Reached root — build the mangled name.
                (if (null? parts) name-str
                    (string-append (apply string-append
                      (map (lambda (p) (string-append p "_"))
                           (reverse parts)))
                      name-str))
                (collect pid
                         (if scope-name (cons scope-name parts) parts))))))))

;; Look up a record type's mangled name given its raw name and scope.
;; Walks the parent chain to find the record binding and returns
;; the mangled name, or the raw name if no mangling needed.
(define (symtab-record-mangled-name name scope-id)
  (if (not *symtab-frames*) #f
      (let* ((str-name (cond ((string? name) name)
                              ((symbol? name) (symbol->string name))
                              (else #f)))
             (sym-name (cond ((symbol? name) name)
                              ((string? name) (string->symbol name))
                              (else #f)))
             (n (vector-length *symtab-frames*)))
        ;; Find which frame has this record binding
        (let search ((sid scope-id))
          (if (not sid) #f
              (let ((frame (vector-ref *symtab-frames* sid)))
                (if (not frame) #f
                    (let ((found (or (assoc name (frame-bindings frame))
                                     (if str-name (assoc str-name (frame-bindings frame)) #f)
                                     (if sym-name (assoc sym-name (frame-bindings frame)) #f))))
                      (if (and found (eq? (cadr found) 'type-def)
                               (symtab-binding-slot found 'record-fields))
                          ;; Found the record — check if it needs mangling
                          ;; by seeing if the same name exists in other frames
                          (let ((others
                                 (let floop ((i 0))
                                   (if (>= i n) #f
                                       (if (= i sid) (floop (+ i 1))
                                           (let ((f (vector-ref *symtab-frames* i)))
                                             (if (not f) (floop (+ i 1))
                                                 (let ((b (or (assoc name (frame-bindings f))
                                                              (if str-name (assoc str-name (frame-bindings f)) #f)
                                                              (if sym-name (assoc sym-name (frame-bindings f)) #f))))
                                                   (if (and b (eq? (cadr b) 'type-def)
                                                            (symtab-binding-slot b 'record-fields))
                                                       #t
                                                       (floop (+ i 1)))))))))))
                            (if others
                                (mangle-type-name name sid)
                                (if (string? name) name (symbol->string name))))
                          ;; Not found here — walk parent
                          (search (frame-parent-id frame)))))))))))

;; Collect all record types from all frames.
;; Returns ((name . ((field-name offset width type) ...)) ...).
;; When two records share the same raw name in different scopes,
;; they get mangled names (scope-prefixed) to avoid collisions.
;; Records with unique names across all scopes keep their raw name.
(define (symtab-all-record-types)
  (if (not *symtab-frames*) '()
      (let ((n (vector-length *symtab-frames*)))
        ;; First pass: collect all records with raw name and frame-id.
        (let ((raw-entries
               (let floop ((i 0) (acc '()))
                 (if (>= i n) (reverse acc)
                     (let ((frame (vector-ref *symtab-frames* i)))
                       (if (not frame) (floop (+ i 1) acc)
                           (let bloop ((bindings (frame-bindings frame)) (acc acc))
                             (cond
                               ((null? bindings) (floop (+ i 1) acc))
                               ((let ((b (car bindings)))
                                  (and (pair? b) (eq? (cadr b) 'type-def)
                                       (symtab-binding-slot b 'record-fields)))
                                => (lambda (rf)
                                     (let ((raw-name (car (car bindings))))
                                       (bloop (cdr bindings)
                                              (cons (list raw-name i (cadr rf))
                                                    acc)))))
                               (else (bloop (cdr bindings) acc))))))))))
          ;; Find raw names that appear more than once (need mangling).
          (let* ((name-counts
                  (let loop ((es raw-entries) (counts '()))
                    (if (null? es) counts
                        (let* ((raw (car (car es)))
                               (key (if (symbol? raw) (symbol->string raw)
                                        (if (string? raw) raw (stringify raw))))
                               (entry (assoc key counts)))
                          (if entry
                              (begin (set-cdr! entry (+ (cdr entry) 1))
                                     (loop (cdr es) counts))
                              (loop (cdr es) (cons (cons key 1) counts)))))))
                 (needs-mangle? (lambda (raw)
                   (let* ((key (if (symbol? raw) (symbol->string raw)
                                   (if (string? raw) raw (stringify raw))))
                          (entry (assoc key name-counts)))
                     (and entry (> (cdr entry) 1))))))
            ;; Second pass: build result with mangled names where needed.
            (let loop ((es raw-entries) (acc '()))
              (if (null? es) (reverse acc)
                  (let* ((e (car es))
                         (raw-name (car e))
                         (fid (cadr e))
                         (fields (caddr e))
                         (name (if (needs-mangle? raw-name)
                                   (mangle-type-name raw-name fid)
                                   (let ((s (if (symbol? raw-name)
                                                (symbol->string raw-name)
                                                raw-name)))
                                     s))))
                    ;; Deduplicate by final name
                    (if (assoc name acc)
                        (loop (cdr es) acc)
                        (loop (cdr es)
                              (cons (cons name fields) acc)))))))))))

;; Find an enum type (non-ordinal) whose value names match the given list.
;; Searches all frames.  Returns the enum type name (symbol) or #f.
(define (symtab-find-enum-by-values value-names)
  (if (or (not *symtab-frames*) (null? value-names)) #f
      (let ((n (vector-length *symtab-frames*)))
        (let floop ((i 0))
          (if (>= i n) #f
              (let ((frame (vector-ref *symtab-frames* i)))
                (if (not frame) (floop (+ i 1))
                    (let bloop ((bindings (frame-bindings frame)))
                      (cond
                        ((null? bindings) (floop (+ i 1)))
                        ((let ((b (car bindings)))
                           (and (pair? b) (eq? (cadr b) 'type-def)
                                (let ((ei (symtab-binding-slot b 'enum-info)))
                                  (and ei (eq? (caddr ei) 'explicit)
                                       (equal? (map car (cadr ei)) value-names)
                                       (car b)))))
                         => (lambda (name) name))
                        (else (bloop (cdr bindings))))))))))))

;; --- Enum helpers ---

;; Lookup a specific enum value by type name and value name.
;; Returns the integer encoding or #f.
(define (symtab-enum-val-lookup type-name value-name)
  (let* ((sym (if (string? type-name) (string->symbol type-name) type-name))
         (info (symtab-enum-info sym 0)))
    (if info
        (let* ((vstr (if (symbol? value-name) (symbol->string value-name) value-name))
               (vsym (if (string? value-name) (string->symbol value-name) value-name))
               (pair (or (assoc vstr info) (assoc vsym info))))
          (if pair (cdr pair) #f))
        #f)))

;; Search all symtab frames for a bare enum constant.
;; Returns (enum-name . integer-value) or #f.
(define (symtab-lookup-enum-constant value-name)
  (if (not *symtab-frames*) #f
      (let ((vstr (if (symbol? value-name) (symbol->string value-name) value-name))
            (vsym (if (string? value-name) (string->symbol value-name) value-name))
            (n (vector-length *symtab-frames*)))
        (let floop ((i 0))
          (if (>= i n) #f
              (let ((frame (vector-ref *symtab-frames* i)))
                (if (not frame) (floop (+ i 1))
                    (let bloop ((bs (frame-bindings frame)))
                      (if (null? bs) (floop (+ i 1))
                          (let* ((b (car bs))
                                 (ei (and (pair? b) (eq? (cadr b) 'type-def)
                                          (symtab-binding-slot b 'enum-info))))
                            (if ei
                                (let* ((info (cadr ei))
                                       (pair (or (assoc vstr info) (assoc vsym info))))
                                  (if pair
                                      (cons (car b) (cdr pair))
                                      (bloop (cdr bs))))
                                (bloop (cdr bs)))))))))))))

;; --- General mutation ---

;; Set a binding in a specific frame.
;; If a binding for NAME exists in scope-id's frame, replace it with
;; (NAME key value).  If not, create a new binding at that frame.
;; Does NOT walk the parent chain — writes to the specified frame only.
(define (symtab-set! name scope-id key value)
  (if (or (not *symtab-frames*) (not scope-id)) #f
      (let ((frame (vector-ref *symtab-frames* scope-id)))
        (if (not frame) #f
            (let* ((str-name (cond ((string? name) name)
                                    ((symbol? name) (symbol->string name))
                                    (else #f)))
                   (sym-name (cond ((symbol? name) name)
                                    ((string? name) (string->symbol name))
                                    (else #f)))
                   (bindings (frame-bindings frame))
                   (found (or (assoc name bindings)
                              (if str-name (assoc str-name bindings) #f)
                              (if sym-name (assoc sym-name bindings) #f))))
              (if found
                  ;; Replace binding in-place
                  (begin (set-cdr! found (list key value)) found)
                  ;; Add new binding to front of frame's binding list
                  (let ((new-binding (list name key value)))
                    (set-cdr! (cddr frame)
                              (cons new-binding (cdddr frame)))
                    new-binding)))))))

;; Look up a qualified constant: Intf.Member where Intf is an import.
;; Returns the constant value or #f.
(define (symtab-qualified-const-value intf-name member-name scope-id)
  (let ((e (symtab-lookup-qualified intf-name member-name scope-id)))
    (and e (eq? (cadr e) 'const-def) (caddr e))))

;; --- Annotation ---

;; Add or update a tagged slot on an existing binding.
;; Finds the binding for name (walking parent chain from scope-id),
;; then adds (tag value) or updates existing (tag ...) slot.
;; Does NOT create a new binding if not found.
(define (symtab-annotate! name scope-id tag value)
  (let ((e (symtab-lookup name scope-id)))
    (if e
        (let ((slot (symtab-binding-slot e tag)))
          (if slot
              ;; Update existing slot
              (set-car! (cdr slot) value)
              ;; Append new slot at the end of the binding
              (let loop ((tail e))
                (if (null? (cdr tail))
                    (set-cdr! tail (list (list tag value)))
                    (loop (cdr tail)))))))))

;; --- Type mutation ---

;; Set the cspc slot of a type-def binding.
;; Finds the binding in the frame where it's defined and replaces
;; the (cspc #f) slot with (cspc actual-type).
(define (symtab-set-cspc-type! name scope-id cspc-type)
  (let ((e (symtab-lookup name scope-id)))
    (if (and e (eq? (cadr e) 'type-def))
        (let ((slot (symtab-binding-slot e 'cspc)))
          (if slot
              (set-car! (cdr slot) cspc-type))))))
