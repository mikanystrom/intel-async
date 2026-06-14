; Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 
;; Code generator for CSP compiler.
;;
;; Generates Modula-3 code for CM3 (Critical Mass Modula-3) with
;; Modula-Scheme package installed.
;;
;; Target is a 64-bit machine of any architecture.  Detailed
;; architecture or endianness should not matter.
;;
;; Author : mika.nystroem@intel.com
;; May, 2025
;;

;; Type predicates.
(define (array-type? t)   (and (pair? t) (eq? (car t) 'array)))
(define (struct-type? t)  (and (pair? t) (eq? (car t) 'structure)))
(define (boolean-type? t) (and (pair? t) (eq? (car t) 'boolean)))
(define (string-type? t)  (and (pair? t) (eq? (car t) 'string)))
;; Check if a CHP-3 type expression represents boolean.
;; Handles both cspc format (boolean ...) and parser format (bool-type).
(define (val-target-boolean? ty)
  (and (pair? ty)
       (let ((tag (car ty)))
         (or (eq? tag 'boolean)
             (eq? tag 'bool-type)))))
(define (integer-type? t)
  (and (pair? t) (eq? (car t) 'integer)))

(define (array-base-type at)
  (if (and (pair? at) (eq? (car at) 'array))
      (array-base-type (caddr at))  ;; recurse on element type
      at))

(define *default-slack* 1)
;;(define *default-slack* (* 100 1000))
;;(define *default-slack* 10)
;;(define *default-slack* 1000)
;; we should get slack from the CSP source code, but for now we don't,
;; so we do it this way

(define *target-word-size* 64) ;; word size of target machine
(define *bwsz*    *target-word-size*)
(define *bwszm1*  (xnum-- *bwsz* 1))

(define m3-word-min 0)
(define m3-word-max (xnum--(xnum-<< 1 *bwsz*) 1))

(define m3-integer-min (xnum-- (xnum-<< *big1* *bwszm1*)))
(define m3-integer-max (xnum-- (xnum-<< *big1* *bwszm1*) *big1*))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define (m3-expand-type type)
  (cond ((boolean-type? type) "BOOLEAN")
        ((string-type?  type) "TEXT")
        ((integer-type? type) (m3-expand-int-type type))
        ((array-type?   type) (m3-expand-array-type type))
        ((struct-type?  type) (m3-expand-struct-type type)) ;; hmm
        (else (error "Unknown type " type))
        )
  )

(define (m3-expand-array-type type)
  ;; this isnt right, this is just an open array
  ;; -- we often need the range.
  (string-append "ARRAY OF " (m3-expand-type (caddr type))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; map identifiers (we could do this so much better directly in M3)
;;

(define (string->integer str1)
  ;; single character symbol sym1
  (char->integer (car (string->list str1))))

(define (symbol->integer sym1)
  ;; single character symbol sym1
  (string->integer (symbol->string sym1)))

(define m3-ident
  ;; this particular piece of code is implemented in M3 for efficiency
  (compose M3Ident.Escape symbol->string))

(define m3-struct (compose (curry sa "struct_") m3-ident))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 
;;
;;

(define (m3-write-port-decl w pdef)
  (w "    " (pad 40 (m3-ident (get-port-id pdef)))
     " : "
     (m3-convert-port-type-array (get-port-def-type pdef))
     " "
     (m3-convert-port-type-scalar (get-port-def-type pdef))
     ".Ref (*:= NIL*) ;" dnl
     )
  (w "    " "(*" (stringify pdef) "*)" dnl)
  )

(define (m3-format-port-ass pdef)
  (let ((ident (m3-ident (get-port-id pdef))))
    (string-append ident " := " ident)
    )
  )

(define (bf x)
  ;; format an exact integer in base 10
  (number->string x 10))

(define (m3-format-hex x)
  ;; format an exact integer as uppercase hex digits (no prefix)
  (CitTextUtils.ToUpper (number->string (abs x) 16)))

(define (m3-format-literal x base)
  ;; format as M3 literal: [sign]<base>_<digits>
  (let ((sign (if (negative? x) "-" ""))
        (prefix (string-append (number->string base 10) "_"))
        (digits (CitTextUtils.ToUpper (number->string (abs x) base))))
    (string-append sign prefix digits)))

(define (m3-native-literal expr)
  (if (not (bigint? expr))
      (error "not a constant integer : " expr)
      (m3-format-literal expr 16)
      );;fi
  )

(define (m3-map-decltype type)
  ;; returns interface
  (define (tag=? t s) (and (pair? t) (eq? (car t) (string->symbol s))))
  (cond ((tag=? type "string") "CspString")
        ((tag=? type "boolean") "CspBoolean")
        ((tag=? type "array")
         (m3-map-decltype (caddr type)))  ;; recurse on element type
        ((tag=? type "open-array")
         (m3-map-decltype (cadr type)))   ;; recurse on element type
        ((tag=? type "structure") #f)
        ((tag=? type "integer")
         (let ((width (cadddr type)))
           (cond ;; CHP-3: pack/unpack produces regular Scheme integers for widths
                 ((and (not (bigint? width))
                       (not (and (number? width) (integer? width))))
                  "DynamicInt")
                 ;; Signed check: (caddr type) is the signed flag.
                 ;; Use eq? #t to avoid treating 0 (the integer zero,
                 ;; sometimes used as "false" by the pipeline) as signed.
                 ((eq? (caddr type) #t)
                  (string-append "SInt" (if (bigint? width) (bf width) (number->string width))))
                 (else
                  (string-append "UInt" (if (bigint? width) (bf width) (number->string width))))
                 );;dnoc
           );;tel
         )
        (else (error "m3-map-decltype : unknown type to map : " type))
        );;dnoc
  )

(define (m3-mask-native-assign lhs-type rhs)
  (if (not (integer-type? lhs-type)) (error))

  (let* ((signed  (eq? (caddr lhs-type) #t))
         (width   (cadddr lhs-type))
         (m3-type (m3-map-decltype lhs-type))
         (sx0    (if signed (sa m3-type "Ops.SignExtend") ""))
         )


    (cond ((and (not (bigint? width))
                (not (and (number? width) (integer? width))))
           (error))

          (else (sa sx0
                    "(Word.And("
                    rhs
                    " , "
                    m3-type
                    ".Mask)) "
                    ))
          )
    )
  )

(define (m3-map-declbuild type)
  ;; returns interface to build
  (define (tag=? t s) (and (pair? t) (eq? (car t) (string->symbol s))))
  (cond ((tag=? type "string")    #f)
        ((tag=? type "boolean")   #f)
        ((tag=? type "array")     #f)
        ((tag=? type "structure") #f)
        ((integer-type? type)
         (let ((width (cadddr type)))
           (cond ((not (bigint? width)) #f)
                 ;; CHP-3: signed flag is #t/#f.  FCSP may use 0/non-zero.
                 ;; Use eq? #t to avoid treating 0 as signed.
                 ((eq? (caddr type) #t)
                  (cons 'SInt width))
                 (else
                  (cons 'UInt width))
                 );;dnoc
           );;tel
         )
        (else (error "m3-map-declbuild : unknown type to map : " type))
        );;dnoc
  )

(define (m3-make-array-decl lo hi of)
  (sa "ARRAY [ " lo " .. " hi " ] OF " of )
  )

(define *m3t* #f)
                     
(define (m3-type type)
  (set! *m3t* type)
  (define (tag=? t s) (and (pair? t) (eq? (car t) (string->symbol s))))
  (let ((decltype (m3-map-decltype type)))
    (cond
          ((tag=? type "array")
           (let ((extent (cadr type))
                 (elem   (caddr type)))
             (m3-make-array-decl
              (m3-native-literal (cadr extent))
              (m3-native-literal (caddr extent))
              (m3-type elem))
             );;tel
           )

          ((tag=? type "open-array")
           (sa "ARRAY OF " (m3-type (cadr type))))

          ((tag=? type "structure")
           ;; CHP-3: if this struct has a generated Type module,
           ;; use struct_Name_Type.T so the variable type matches
           ;; the Channel's Type.T exactly.
           (let ((sn (struct-type-name type)))
             (if (and (chp3-mode?)
                      (assoc (stringify type) *generated-type-modules*))
                 (string-append "struct_"
                   (m3-safe-name (if (symbol? sn) (symbol->string sn) sn))
                   "_Type.T")
                 (m3-struct sn))))

          (decltype (sa decltype ".T"))

          (else (error))
          );;dnoc
    );;tel
  )
           
(define (m3-convert-vardecl v1)
  (dis "m3-convert-vardecl : v1 : " v1 dnl)
  (let ((id (get-var1-id v1))
        (ty (get-decl1-type (get-var1-decl1 v1)))
        )
    (string-append (pad 40 (m3-ident id)) " : " (m3-type ty) " (*" (stringify v1) "*);")
    )
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define get-field-id cadadr)

(define get-field-type caddr)

(define get-field-dir cadddr) ;; shd. return 'none

(define get-field-init cddddr) ;; returns a list of one elem or '()

(define (m3-convert-fielddecl fd)
  (dis "m3-convert-fielddecl : fd : " fd dnl)
  (let ((id (get-field-id   fd))
        (ty (get-field-type fd))
        )
    (string-append (pad 40 (m3-ident id)) " : " (m3-type ty) " (*" (stringify fd) "*);")
    )
  )

(define (m3-convert-pack-unpack w m3nm sd)
  ;; generate native pack/unpack for fixed-width structs only

    (w "PROCEDURE " m3nm "_unpack_native(VAR s : " m3nm "; x : NativeInt.T) : NativeInt.T =" dnl
       "  BEGIN" dnl)
    (map (yrruc w ";" dnl)
         (m3-make-unpack-body "s" "x" sd))
    (w
     "    RETURN x" dnl
     "  END " m3nm "_unpack_native;" dnl
       dnl
       )

    (w "PROCEDURE " m3nm "_pack_native(x : NativeInt.T; READONLY s : " m3nm ") : NativeInt.T =" dnl
       "  BEGIN" dnl)
       (map (yrruc w ";" dnl)
            (m3-make-pack-body "x" "s" sd))
       (w
     "    RETURN x" dnl
     "  END " m3nm "_pack_native;" dnl
       dnl
       )
)

;; Emit just the TYPE declaration for a struct (for .i3 export).
(define (m3-convert-structdecl-type-only sd)
  (let* ((nm   (cadr sd))
         (m3nm (m3-struct nm))
         (fds  (cddr sd))
         (wx   (Wx.New)))
    (define (w . x) (Wx.PutText wx (apply string-append x)))
    (w "TYPE " m3nm " = RECORD" dnl)
    (map (yrruc (curry w "  ") dnl)
         (map m3-convert-fielddecl fds))
    (w "END;" dnl)
    (Wx.ToText wx)))

(define (m3-convert-structdecl pc sd)
  ;;
  ;; make all the routines associated with a struct type
  ;;
  ;; That is:
  ;; -- pack/unpack
  ;; -- initialization
  ;; -- assignment
  ;;

  (dis "m3-convert-structdecl : sd    : " sd dnl)
  (let* ((nm    (cadr sd))
         (m3nm  (m3-struct nm))
         (fds   (cddr sd))
         (wx    (Wx.New))
         (width (structdecl-width sd))
         )
    (define (w . x) (Wx.PutText wx (apply string-append x)))

    (dis "m3-convert-structdecl : width : " width dnl)

    ;; Skip TYPE declaration if already emitted in the .i3 interface.
    (if (not (member nm *procedure-interface-struct-types*))
        (begin
          (w "TYPE " m3nm " = RECORD" dnl)
          (map (yrruc (curry w "  ") dnl)
               (map m3-convert-fielddecl fds))
          (w "END;" dnl
             dnl)))

    (if (> width 0)
        (m3-convert-pack-unpack w m3nm sd))

    (w "PROCEDURE " m3nm "_initialize(VAR s : " m3nm ") = " dnl
       "  BEGIN" dnl)
    (map (yrruc w ";" dnl)
         (m3-make-init-body pc "s" sd))
    (w
       "  END " m3nm "_initialize;" dnl
       dnl
       )

    (w "PROCEDURE " m3nm "_assign(VAR tgt : " m3nm " ; READONLY src : " m3nm " ) = " dnl
       "  BEGIN" dnl)
    (map (yrruc w ";" dnl)
         (m3-make-assign-body pc "tgt" "src" sd))
    (w
       "  END " m3nm "_assign;" dnl
       dnl
       )
    (Wx.ToText wx)
    )
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; struct pack/unpack details
;;

(define *sd* #f)

(define (m3-make-pack-field m3tgt m3src fd)
  (let* ((ty     (get-decl1-type fd))

         (aty    (array-base-type ty))
         (adims  (array-dims ty))

         (id     (get-decl1-id fd))
         (m3id   (m3-ident id))
         (packer (m3-type-packer "pack" (if aty aty ty)))
         )
    (m3-initialize-array
     (lambda(txt)
       (sa m3tgt " := " packer "(" m3tgt " , " txt  ")"))
     (sa m3src "." m3id)
     adims
     'pack_field
     )
    )
  )

(define (m3-make-unpack-field m3tgt m3src fd)
  (let* ((ty     (get-decl1-type fd))

         (aty    (array-base-type ty))
         (adims  (array-dims ty))

         (id     (get-decl1-id fd))
         (m3id   (m3-ident id))
         (packer (m3-type-packer "unpack" (if aty aty ty)))
         )
    (m3-initialize-array
     (lambda(txt)
       (sa m3src " := " packer "(" txt" , x " ")"))
     (sa m3tgt "." m3id)
     (- adims)
     'unpack_field
     )
    )
  )

(define (m3-type-packer whch type)
  (cond ((integer-type? type)
         (sa (m3-map-decltype type) "Ops." whch "_native"))

        ((boolean-type? type)
         (sa (m3-map-decltype type) "." whch "_native"))

        ((struct-type? type)
         (sa (m3-struct (caddr type)) "_" whch "_native"))

        (else (error "m3-type-packer : no proc for packing " type))

        );;dnoc
  )

(define (m3-make-pack-body m3tgt m3src sd)
  (set! *sd* sd)
  (dis "m3-make-pack-body : sd : " (stringify sd) dnl)
  (let ((fields (cddr sd)))
    (map (curry m3-make-pack-field m3tgt m3src) fields)
    )
  )

(define (m3-make-unpack-body m3tgt m3src sd)
  (set! *sd* sd)
  (dis "m3-make-unpack-body : sd : " (stringify sd) dnl)
  (let ((fields (cddr sd)))
    (map (curry m3-make-unpack-field m3tgt m3src) (reverse fields))
    )
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; struct initialization details
;;

(define (m3-make-init-field pc m3tgt fd)
  (let* ((ty     (get-decl1-type fd))
         (aty    (array-base-type ty))
         (id     (get-decl1-id fd))
         (m3id   (m3-ident id))
         (iv     (get-decl1-init fd))
         (adims  (array-dims ty))
         )
          
    (define (m3init t)
      (cond
       ((struct-type? aty)
        (let* ((snm    (struct-type-name aty))
               (m3snm  (m3-struct snm))
               )
          (sa m3snm "_initialize(" t ")")
          );;tel*
        )
       
       ((null? iv) ;; iv is *always* null for arrays 
        (sa t ":= " (m3-default-init-value aty)))

       ;; below here, not an array, so aty = ty
       ((string-type? ty) (sa t ":= \"" iv "\""))
       
       ((boolean-type? ty)
        (sa t " := " (if iv "TRUE" "FALSE")))
       
       ((m3-natively-representable-type? ty)
        (sa t " := " (m3-native-literal iv)))
       
       ((integer-type? ty)
        (sa t " := Mpz.New(); "
            "Mpz.set(" t ", " (make-dynamic-constant! pc iv) ")"))
       
       (else (error "m3-make-init-field : can't initialize type : " ty dnl))
       );;dnoc
      );;enifed
    
  
  ;; If it is an array, we need to build the array calls
  ;; using the code from m3-initialize-array
  
  (m3-initialize-array
   m3init
   (sa m3tgt "." m3id)
   adims
   'init_field
   )
  );;*tel
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; struct assignment details
;;

(define (m3-make-assign-field pc m3tgt m3src fd)
  (dis "m3-make-assign-field : m3tgt : " m3tgt dnl)
  (dis "m3-make-assign-field : m3src : " m3src dnl)
  (dis "m3-make-assign-field : fd    : " fd dnl)
  (let* ((ty     (get-decl1-type fd))
         (aty    (array-base-type ty))
         (id     (get-decl1-id fd))
         (m3id   (m3-ident id))
         (iv     (get-decl1-init fd))
         (adims  (array-dims ty))
         )
    
    (define (m3ass t s)
      (cond
       ((struct-type? aty)
        
        (let* ((snm    (struct-type-name aty))
               (m3snm  (m3-struct snm))
               )
          (sa m3snm "_assign(" t " , " s ")")
          );;tel*
        )
       
       ((and
         (integer-type? aty)
         (not 
          (m3-natively-representable-type? aty)))
        
        (sa "Mpz.set(" t " , " s ")"))
       
       (else (sa t " := " s ))
       );;dnoc
      );;enifed
    
    ;; If it is an array, we need to build the array calls
    ;; using the code from m3-initialize-array
    
    (m3-initialize-array
     (lambda(txt)
       (m3ass (CitTextUtils.ReplacePrefix txt m3src m3tgt) txt))
     (sa m3src "." m3id)
     adims
     'assign_field
     )
    );;*tel
  )

(define (m3-default-init-value type)
  (cond ((string-type? type)  "\"\"")
        ((boolean-type? type) "FALSE")
        ((m3-natively-representable-type? type)
         "0")
        ((integer-type? type)
         "Mpz.NewInt(0)"
         )
        (else (error "m3-default-init-value : unknown type : " type))
        )
  )

(define (m3-make-init-body pc m3tgt sd)
  (set! *sd* sd)
  (dis "m3-make-init-body : sd : " (stringify sd) dnl)
  (let ((fields (cddr sd)))
    ;; here we want to walk the fields, calling the type packer for
    ;; each field. (m3-make-pack-field)
    
    (map (curry m3-make-init-field pc m3tgt) fields)
    )
  )

(define (m3-make-assign-body pc m3tgt m3src sd)
  (set! *sd* sd)
  (dis "m3-make-assign-body : sd : " (stringify sd) dnl)
  (let ((fields (cddr sd)))
    ;; here we want to walk the fields, calling the type packer for
    ;; each field. (m3-make-pack-field)
    
    (map (curry m3-make-assign-field pc m3tgt m3src) fields)
    )
  )


;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; variable placement for the process
;;

(define (m3-frame-variables the-blocks the-decls cell-info)

  ;; the "frame variables" are the variables that need to be 
  ;; declared in the process frame.  They include:
  ;; (1) variables that are shared across blocks
  ;; (2) variables expensive to initialize : dynamic ints
  ;; (3) variables expensive to initialize : arrays

  (let* ((svars (get-shared-variables the-blocks cell-info))
         (dvars
          (map get-var1-id
               (filter
                (compose m3-dynamic-int-type? get-var1-type)
                the-decls)))
         (wvars
          (map get-var1-id
               (filter
                (compose m3-wide-int-type? get-var1-type)
                the-decls)))

         (avars
          (map get-var1-id
               (filter
                (compose array-type? get-var1-type)
                the-decls)))
         (tvars
          (map get-var1-id
               (filter
                (compose struct-type? get-var1-type)
                the-decls)))

          )
    (set-union svars dvars wvars avars tvars)
    )
  )

(define (m3-write-shared-locals w the-blocks cell-info the-decls)
  (let* ((shared-local-ids (m3-frame-variables the-blocks the-decls cell-info))
         (v1s              (map (curry find-decl the-decls) shared-local-ids))
         )
    (w "    (* shared locals list *)" dnl)
    (map (lambda(dt) (w "    " dt dnl))
         (map m3-convert-vardecl (filter identity v1s)))

    (w dnl
       "    (* dynamic scratchpad *)" dnl)
    (w "    " (pad 40 "a, b, c") " : DynamicInt.T;" dnl)
    );;*tel
  )

(define (m3-closure-type-text fork-count)

  ;; pass #f or the pair of (L<x> . <cnt>)
  (if fork-count
      (sa "ARRAY [ 0 .. ("(cdr fork-count)" - 1) ] OF Process.Closure" )
      "Closure")
  )

(define (m3-write-process-closure-list w the-blocks fork-counts)
  (w "    (* closures *)" dnl)

  (define (do-one-id lab-id)
    (dis "do-one-id : " lab-id dnl)
    (let* ((btag  (m3-ident lab-id))
           (count (assoc lab-id fork-counts))
           (type  (m3-closure-type-text count))
           )
      
      (w "    " (pad 40 btag "_Cl") " : "type";" dnl)
      );;*tel
    )
      
  (let ((the-ids
         (uniq eq? (map cadr (map get-block-label (cdr the-blocks))))))

    (map do-one-id the-ids)
    )
  )

(define (m3-write-process-fork-counters w fork-counts)
  (w "    (* fork counters *)" dnl)

  (map (lambda(fc)
         (let* ((cvar (m3-ident (symbol-append 'fork-counter- (car fc)))))
           (w "    " (pad 40 cvar) " : [ 0 .. " (cdr fc) " ];" dnl)
           );;*tel
         )
       fork-counts
       );;pam
  )

(define (m3-write-proc-public-frame-decl
         w port-tbl the-blocks cell-info the-decls fork-counts)
    
    (w dnl
       "TYPE" dnl)
    (w "  Frame <: PubFrame;" dnl
       dnl)
    (w "  PubFrame = Process.Frame OBJECT" dnl)
    (m3-write-port-list w cell-info)
    (w dnl)
    (w "  END;" dnl dnl)

  )

(define (m3-write-proc-private-frame-decl
         w port-tbl the-blocks cell-info the-decls fork-counts)
    
    (w dnl
       "REVEAL" dnl)
    (w "  Frame = PubFrame BRANDED Brand & \" Frame \" OBJECT" dnl)
    (m3-write-shared-locals w the-blocks cell-info the-decls)
    (w dnl)
    (m3-write-process-closure-list w the-blocks fork-counts)
    (w dnl)
    (m3-write-process-fork-counters w fork-counts)
    (w dnl)
    (w "  OVERRIDES" dnl)
    (w "    start := Start;" dnl)
    (w "  END;" dnl dnl)

  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define (m3-write-block-decl w)
  (w dnl
     "TYPE Block = PROCEDURE (cl : Closure) : BOOLEAN;" dnl
     dnl)
  )

(define (get-all-labels the-blocks)
  (map cadr (filter identity (map (curry find-stmt 'label) the-blocks)))
  )

(define (get-fork-labels label-lst)
  (multi label-lst)
  )

(define (count-occurrences eq? lst of)
  (let loop ((p lst)
             (cnt 0))
    (cond ((null? p) cnt)
          ((eq? of (car p)) (loop (cdr p) (+ cnt 1)))
          (else             (loop (cdr p) cnt))
          )
    )
  )

(define (get-fork-label-counts the-blocks)
  (let* ((labels       (get-all-labels the-blocks))
         (fork-labels  (multi labels)))
    (map (lambda(m) (cons m
                          (count-occurrences eq? labels m)))
         fork-labels)))
  
(define (m3-write-closure-decl w)
  (w dnl
     "TYPE" dnl
     "  Closure = Process.Closure OBJECT" dnl
     "    frame  :  Frame;" dnl
     "    block  :  Block;" dnl
     "  OVERRIDES" dnl
     "    run := Run;" dnl
     "  END;" dnl
     dnl
     "PROCEDURE Run(cl : Closure) = BEGIN EVAL cl.block(cl) END Run;" dnl
     dnl
     )
  )

(define (m3-write-port-list w cell-info)
  (let ((plist (get-ports cell-info)))

    (w "    (* port list *)" dnl)
  
    (map (curry m3-write-port-decl w) plist) 
    )
  )

(define (m3-write-build-signature w cell-info)
  (w dnl
     "PROCEDURE Build( name : TEXT;" dnl)
  (m3-write-port-list w cell-info)
  (w ") : Frame ")
  )

(define (m3-write-start-signature w cell-info)
  (w dnl
     "PROCEDURE Start(frame : Frame)")
  )

(define (m3-write-build-decl w cell-info)
  (m3-write-build-signature w cell-info)
  (w ";" dnl dnl)
  )

(define (m3-write-start-decl w cell-info)
  (m3-write-start-signature w cell-info)
  (w ";" dnl dnl)
  )

(define (indent-writer w by) (lambda x (apply w (cons by x))))

(define (suffix-writer w by) (lambda x (apply w (append x (list by)))))

(define (m3-mark-reader-writer whch w pc id)
    ;;  (w "<*ASSERT " m3id ".reader = NIL*>" dnl)
  (let* ((cell-info (pc-cell-info pc))
         (port-tbl  (pc-port-tbl pc))
         (port-def  (port-tbl 'retrieve id))
         (m3id      (m3-ident id))
         (is-array  (array-port? port-def))
         )
    (define construct-operation
      (lambda(txt)
        (let ((res
               (case whch
                 ((writer)         (sa txt ".markWriter(frame)"))
                 ((reader)         (sa txt ".markReader(frame)"))
                 ((surrogate)
                  (sa txt " := CspChannel.CheckSurrogate("txt " , frame)"))
                 (else (error)))))
                  res)
        )
      )

    (if is-array
        (let ((dims (array-dims (get-port-channel port-def))))
          (dis "dims : " dims dnl)
          (dis "whch : " whch dnl)
          (w (m3-initialize-array
              construct-operation
              (sa "frame." m3id)
           dims
           'mark_rw
           ))
          )

        (w (construct-operation (sa "frame." m3id)) dnl)
        )

        (w     ";"       dnl)
        )
  )

(define (m3-mark-reader w pc id)
  (m3-mark-reader-writer 'reader w pc id))

(define (m3-mark-writer w pc id)
  (m3-mark-reader-writer 'writer w pc id))

(define (m3-check-surrogate w pc id)
  (m3-mark-reader-writer 'surrogate w pc id))
  

(define (get-port-channel pdef)
   (cadddr pdef))

(define (node-port? pdef)
  (or 
   (eq? 'node (car (get-port-channel pdef)))
   (and (array-port? pdef)
        (eq? 'node (car (array-channel-base (get-port-channel pdef)))))))

(define (array-channel-base cdef)
  (if (eq? 'array (car cdef))
      (array-channel-base (caddr cdef))
      cdef)
  )

(define (channel-port? pdef)
  (or 
   (eq? 'channel (car (get-port-channel pdef)))
   (and (array-port? pdef)
        (eq? 'channel (car (array-channel-base (get-port-channel pdef)))))))
  
(define (array-port? pdef)
  (eq? 'array (car (get-port-channel pdef))))

(define (m3-make-csp-channel cdef)
  (dis "m3-make-csp-channel : cdef : " cdef dnl)
  (cond ((eq? 'array (car cdef))
         (CspPort.NewArray
          (CspPort.NewRange (cadadr cdef) (caddadr cdef))
          (m3-make-csp-channel (caddr cdef))))

        ((eq? 'node (car cdef))
         (CspPort.NewScalar 'Node (caddr cdef) 'node))

        ((eq? 'channel (car cdef))
         (CspPort.NewScalar 'Channel (caaddr cdef) (cadr cdef)))

        (else (error "m3-make-csp-channel : " cdef)))
  )

(define td #f)

(define (m3-format-mpz-new arr-tbl id)
  (let* ((arrdef    (arr-tbl 'retrieve id))
         (arrdims   (if (eq? arrdef '*hash-table-search-failed*)
                        0
                        (array-dims arrdef))))
    
    (sa
     (m3-initialize-array
      (lambda(stuff) (sa stuff  " := Mpz.New()"))
      (sa "frame." (M3Ident.Escape (symbol->string id)))
      arrdims
      'mpz_new
      )
     ";" dnl
     )
    )
  )

(define (m3-write-start-defn w cell-info the-blocks pc)
  (m3-write-start-signature w cell-info)
  (w " = " dnl)
  (w "  BEGIN" dnl)

  ;;
  ;; here we need to insert CheckSurrogate for each Channel
  ;;

  (let* ((proc-ports (get-ports cell-info))
         (iw (indent-writer w "     "))
         (chanlist (filter channel-port? proc-ports))
         (ids      (map get-port-id chanlist)))
    (map (curry m3-check-surrogate iw pc) ids
         )
    (w dnl))
  
  (w "    Scheduler.Schedule(frame." (m3-ident (cadar the-blocks))"_Cl)" dnl)
  (w "  END Start;" dnl
     dnl
     )
  )
       
(define (m3-write-build-defn w
                             cell-info the-blocks the-decls fork-counts
                             arr-tbl
                             pc)
  (define *comma-indent* "                     ,")
  (let ((proc-ports (get-ports cell-info)))
    (m3-write-build-signature w cell-info)
    (w " = " dnl)
    (w "  BEGIN" dnl)
    (w "    WITH frame = NEW(Frame," dnl
       "                     typeName := Brand," dnl
       "                     name := name," dnl
       "                     id := Process.NextFrameId()" dnl)

    (let ((asslist (map m3-format-port-ass proc-ports)))
      (map (lambda(ass)
             (w *comma-indent* ass  dnl))
           asslist)
      );;tel

    (set! td the-decls)
    
    (let ((iw (indent-writer w *comma-indent*)))
      (iw "a := Mpz.New()" dnl)
      (iw "b := Mpz.New()" dnl)
      (iw "c := Mpz.New()" dnl)
      )
  
    (w "      ) DO" dnl
       dnl
       "frame.dummy := NEW(Closure, name := \"**DUMMY**\", frameId := frame.id, fr := frame);" dnl
       "CspSim.RegisterProcess(frame);" dnl
       dnl)

    (let*((dynamics (filter (compose m3-dynamic-int-type? get-var1-type)

                            the-decls))
          (wides (filter (compose m3-wide-int-type? get-var1-type)

                         the-decls))

          (mpzs (set-union dynamics wides))
          )

      ;; write in initialization of Mpz variables
      (dis "dynamics : " dynamics dnl)
      (dis "wides    : " wides dnl)
      (dis "mpzs     : " mpzs dnl)
      
      (map w
           (map (curry m3-format-mpz-new arr-tbl) (map get-var1-id mpzs)))
      );;tel

    ;; initialize structs
    (let* ((frame-vars (m3-frame-variables text9 *the-decls* *cellinfo*))
           (structs  (filter (compose (yrruc member frame-vars)
                                      get-var1-id)
                             (filter (compose struct-type?
                                              (compose array-base-type get-var1-type))
                                     the-decls))))
      (dis "frame-vars    : " frame-vars dnl)
      (dis "frame-structs : " structs dnl)
      (w "BEGIN" dnl)
      (map w (map m3-format-struct-init
                  (map get-var1-id structs)
                  (map get-var1-type structs)))
      (w " END;" dnl)
                  
      );;*tel

    ;; build body
    (let ((iw (indent-writer w "     ")))


      ;; mark channels as read and written by us
      
      (let* ((inlist (filter channel-port? (filter input-port? proc-ports)))
             (ids    (map get-port-id inlist))
             )
        (map (curry m3-mark-reader iw pc) ids)
        )
      (w dnl)
      
      (let* ((outlist (filter channel-port? (filter output-port? proc-ports)))
             (ids    (map get-port-id outlist))
             )
        (map (curry m3-mark-writer iw pc) ids)
        )

      (w dnl)

      (let* ((blk-labels 
              (uniq eq?
                    (map cadr
                         (map get-block-label (cdr the-blocks)))))
             (iiw (indent-writer iw (pad 22 "")))
             )
        (map
         (lambda(lab)
           (let ((m3lab (m3-ident lab))
                 (count (assoc lab fork-counts)))

             (if count

                 (begin ;; a fork
                   (iw  (pad 22 "frame." m3lab "_Cl")
                        " := " (m3-closure-type-text count) " { "dnl)
                   (count-execute
                    (cdr count)
                    (lambda(i)
                      (iw (pad 22 "") "   NEW(Closure," dnl)
                      (iiw "       name    := \"" lab "\"," dnl)
                      (iiw "       id      := Process.NextId()," dnl)
                      (iiw "       frameId := frame.id," dnl)
                      (iiw "       fr      := frame," dnl)
                      (iiw "       frame   := frame," dnl)
                      (iiw "       block   := Block_" m3lab "_" i "," dnl)
                      (iiw "       text    := Text_"  m3lab "_" i ")" dnl
                           (if (= i (- (cdr count) 1)) "" ",") ;; blah!
                           dnl)
                      
                      )
                    );;etucexe-tnuoc
                   (iw "};" dnl dnl)
                   (iw "CspSim.RegisterClosures(frame." m3lab "_Cl);" dnl
                       dnl)
                   );;nigeb
                 
                 (begin  ;; not a fork
                   (iw  (pad 22 "frame." m3lab "_Cl")
                        " := NEW(Closure," dnl)
                   (iiw "        name    := \"" lab "\"," dnl)
                   (iiw "        id      := Process.NextId()," dnl)
                   (iiw "        frameId := frame.id," dnl)
                   (iiw "        fr      := frame," dnl)
                   (iiw "        frame   := frame," dnl)
                   (iiw "        block   := Block_" m3lab "," dnl)
                   (iiw "        text    := Text_"  m3lab ");" dnl dnl)
                   (iw "CspSim.RegisterClosure(frame." m3lab "_Cl);" dnl
                       dnl)

                   );;nigeb
                 )
             )
           )
         blk-labels)
        );;*tel

      );;tel (iw)
    
    (w "      RETURN frame" dnl)
    (w "    END(*WITH*)" dnl)
    (w "  END Build;" dnl dnl)
    )
  )

(define (m3-write-imports w intfs)
  (dis "m3-write-imports : intfs : " intfs dnl)
  
  (w "<*NOWARN*>IMPORT CspCompiledProcess AS Process;" dnl)
  (w "<*NOWARN*>IMPORT CspCompiledScheduler1 AS Scheduler;" dnl)
  (w "<*NOWARN*>IMPORT CspSim;" dnl)
  (w "<*NOWARN*>IMPORT CspString, Fmt;" dnl)
  (w "<*NOWARN*>IMPORT CspBoolean;" dnl)
  (w "<*NOWARN*>IMPORT CspIntrinsics;" dnl)
  (w "<*NOWARN*>IMPORT CspDebug, Debug;" dnl)
  (w "<*NOWARN*>IMPORT NativeInt, DynamicInt;" dnl)
  (w "<*NOWARN*>IMPORT NativeInt AS NativeIntOps, DynamicInt AS DynamicIntOps;" dnl)
  (w "<*NOWARN*>IMPORT Word;" dnl)
  ;; CHP-3: procedure bindings record
  (if (chp3-mode?)
      (w "<*NOWARN*>IMPORT CastChpBindings;" dnl))
  (w "<*NOWARN*>IMPORT Text;" dnl)
  (w "<*NOWARN*>IMPORT CspChannel;" dnl)
  ;; CHP-3: import BoolChan and BoolType if any port uses bool channels
  (if (member 'BoolChan (map car intfs))
      (begin (w "<*NOWARN*>IMPORT BoolChan;" dnl)
             (w "<*NOWARN*>IMPORT BoolType;" dnl)))
  ;; CHP-3: import record Type and Chan modules
  (for-each
   (lambda (i)
     (if (eq? 'RecordChan (car i))
         (let* ((rn (cdr i))
                (ns (m3-safe-name (if (symbol? rn) (symbol->string rn) rn)))
                (type-mod (string-append "struct_" ns "_Type"))
                (chan-mod (string-append "struct_" ns "_Chan")))
           (w "<*NOWARN*>IMPORT " type-mod ";" dnl)
           (w "<*NOWARN*>IMPORT " chan-mod ";" dnl))))
   intfs)
  (map (lambda(intf)(w "IMPORT " intf ";" dnl))
       (map format-intf-name
            ;; Filter out BoolChan, RecordChan — imported explicitly above
            (filter (lambda(i)(and (not (eq? 'BoolChan   (car i)))
                                   (not (eq? 'RecordChan (car i)))))
                    intfs)))
  )

(define *map-chantypes* ;; these are types generated by generics..
  '((UIntChan UInt Chan)
    (SIntChan SInt Chan)
    (UIntOps UInt Ops)
    (SIntOps SInt Ops))
  )

(define (format-intf-name intf-pair)
  (let* ((n  (car intf-pair))
         (w  (cdr intf-pair))
         (ws (number->string w))
         (m  (assoc n *map-chantypes*))
         )
    (if (eq? 'Node n)
        (sa "NodeUInt" (number->string w) " AS Node" ws)
        (if m
            (sa (format-intf-name (cons (cadr m) w))
                (symbol->string (caddr m)))
            (sa (symbol->string n) ws)
            )
        )
    )
  )

(define (m3-convert-port-type-array ptype)
  ;; return string name of interface that defines the channel type
  ;; requested by the CSP code

  (dis "m3-convert-port-type-array " ptype dnl)

  (if (array? ptype)
      (let ((extent (array-extent   ptype))
            (base   (array-elemtype ptype)))
        (m3-make-array-decl
         (m3-native-literal (cadr extent))
         (m3-native-literal (caddr extent))
         (m3-convert-port-type-array base)))
      "")
  )

;; Derive Channel module name from a cspc type expression.
;; Calls m3-gen-type-module to get the Type module name, then
;; strips trailing "Type" if present and appends "Chan".
(define (m3-cspc-type-to-chan-name cspc-type)
  (let* ((tmod (m3-gen-type-module cspc-type "."))
         (len  (string-length tmod)))
    (if (and (> len 4)
             (string=? (substring tmod (- len 4) len) "Type"))
        (string-append (substring tmod 0 (- len 4)) "Chan")
        (string-append tmod "Chan"))))

(define (m3-convert-port-type-scalar ptype)
  ;; return string name of interface that defines the channel type
  ;; requested by the CSP code

  (dis "m3-convert-port-type-scalar " ptype dnl)

  (if (array? ptype)
      (m3-convert-port-type-scalar (caddr ptype))
      
      (let ((stype (port-type-short ptype)))
        (case (car stype)
          ((node) (string-append "Node" (number->string (cadr stype) 10)))
          ((bd)   (string-append "UInt" (number->string (cadr stype) 10) "Chan"))
          ((bool) "BoolChan")   ;; CHP-3: typed boolean channel
          ;; CHP-3: record-typed channel — struct_<name>_Chan
          ((record)
           (let ((rn (cadr stype)))
             (string-append "struct_" (m3-safe-name
                                       (if (symbol? rn) (symbol->string rn) rn))
                            "_Chan")))
          ((CAST3-GENERIC)
           (m3-cspc-type-to-chan-name (cadr stype)))
          (else (error))
          )
        )
      )
  )

(define (m3-convert-port-type ptype)
  (sa (m3-convert-port-type-array ptype) (m3-convert-port-type-scalar ptype)))

(define cptbt #f)

;; Returns (Kind . param) for FCSP channels, #f for CAST3-GENERIC.
;; CAST3 channel type modules are generated from the struct table.
(define (m3-convert-port-type-build ptype)
  (set! cptbt ptype)
  (dis "m3-convert-port-type-build : " ptype dnl)
  (if (array? ptype)
      (m3-convert-port-type-build (caddr ptype))
      (let ((stype (port-type-short ptype)))
        (case (car stype)
          ((node)  (cons 'Node (cadr stype)))
          ((bd)    (cons 'UInt (cadr stype)))
          ((bool)  (cons 'BoolChan 0))   ;; CHP-3: BoolChan (no width suffix)
          ;; CHP-3: record-typed channel
          ((record) (cons 'RecordChan (cadr stype)))
          ((CAST3-GENERIC)
           (let ((cspc-type (cadr stype)))
             (cond ((and (pair? cspc-type) (eq? (car cspc-type) 'boolean))
                    (cons 'BoolChan 1))
                   ((and (pair? cspc-type) (eq? (car cspc-type) 'integer))
                    (let ((w (cadddr cspc-type)))
                      (cond ((and (number? w) (eq? (caddr cspc-type) #t))
                             (cons 'SInt w))
                            ((number? w)
                             (cons 'UInt w))
                            (else (cons 'DynamicInt -1)))))
                   ((and (pair? cspc-type) (eq? (car cspc-type) 'structure))
                    (cons 'RecordChan (caddr cspc-type)))
                   (else #f))))
          (else (error))
          )
        )
      );;fi
  )

(define (m3-convert-port-ass-type ptype)
  ;; return string name of interface that defines the assignable data
  ;; on a port requested by the CSP code
  (dis "m3-convert-port-ass-type : " ptype dnl)
  (if (array? ptype)
      (m3-convert-port-ass-type (caddr ptype))

      (let ((stype (port-type-short ptype)))
        (case (car stype)
          ((node) (string-append "UInt" (number->string (cadr stype) 10)))
          ((bd)   (string-append "UInt" (number->string (cadr stype) 10)))
          ((bool) "BoolType")    ;; CHP-3: data is BoolType.T = BOOLEAN
          ((ref)  "DynamicInt")  ;; CHP-3: data is DynamicInt.T
          ;; CHP-3: record-typed channel — data is struct_<name>_Type.T
          ((record)
           (let ((rn (cadr stype)))
             (string-append "struct_" (m3-safe-name
                                       (if (symbol? rn) (symbol->string rn) rn))
                            "_Type")))
          ((CAST3-GENERIC) (m3-gen-type-module (cadr stype) "."))
          (else (error))
          )
        )
      )
  )

(define (m3-convert-port-ass-bits ptype)
  (dis "m3-convert-port-ass-bits ptype " ptype dnl)
  (if (array? ptype)
      (m3-convert-port-ass-bits (caddr ptype))
      (let ((stype (port-type-short ptype)))
        (cond ((eq? 'CAST3-GENERIC (car stype)) '*cast3-unused*)
              (else
               (if (not (pair? stype))
                   (error "m3-convert-port-ass-bits : bad type " ptype))
               (dis "m3-convert-port-ass-bits stype " stype dnl)
               (cadr stype)))))
  )

(define (m3-convert-port-ass-category ptype)
  (let* ((base  (if (array? ptype) (caddr ptype) ptype))
         (stype (port-type-short base)))
    (cond ((eq? 'CAST3-GENERIC (car stype)) '*cast3-unused*)
          ((eq? 'ref    (car stype)) 'dynamic) ;; CHP-3: ref is always dynamic
          ((eq? 'bool   (car stype)) 'native)  ;; CHP-3: bool is native
          ((eq? 'record (car stype)) 'native)  ;; CHP-3: record is native (typed channel)
          (else
           (let ((bits (m3-convert-port-ass-bits ptype)))
             (if (> bits *target-word-size*) 'wide 'native))))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define (declared-type pc expr)

  (dis "declared-type : expr " expr dnl)
  
  ;;
  ;; This is similar to derive-type in the front-end;
  ;; the difference is that derive-type actually ignores declared bit
  ;; widths, so that these can be inferred later.
  ;;
  ;; Here, we have already inferred the bit widths, so we need to pull
  ;; them out of our tables.
  ;; 
  
  (let ((symtab       (pc-symtab     pc))
        (cell-info    (pc-cell-info  pc))
        (struct-tbl   (pc-struct-tbl pc)))
    (if (not (designator? expr))
        (if (and (chp3-mode?) (or (number? expr) (boolean? expr)))
            ;; CHP-3: bare literals appearing where declared-type
            ;; expects designators — return a compatible integer type
            (error "declared-type: bare literal has no declared type context" expr)
            (error "declared-type : not a designator : " expr)))

    (let* ((declared-id (get-designator-id expr))
           (id-type     (symtab 'retrieve declared-id)))
      (cond ((array-access? expr)
             (let ((res
                    (peel-array (declared-type pc (array-accessee expr)))))
               (dis "declared-type array-access : res : " res dnl)
               res
               )
             )

            ((member-access? expr)
             (let* ((base-type (declared-type
                                pc (member-accessee expr) ))
                    (struct-def
                     (struct-tbl 'retrieve (get-struct-name base-type)))
                    
                    (struct-flds (get-struct-decl-fields struct-def))
                    (accesser   (member-accesser expr))
                    (res
                     (get-struct-decl-field-type struct-def accesser))
                    )
               (dis "declared-type member-access : res : " res dnl)
               res
               )
             )

            ((bits? expr) (error) )  ;; do we support LHS bits?  I forget...

            (else
             (dis "declared-type id-type : " id-type dnl)
             id-type)
            );;dnoc
         );;*let
    );;tel
  )

(define (m3-derive-type pc expr)
  (let ((symtab       (pc-symtab     pc))
        (cell-info    (pc-cell-info  pc))
        (struct-tbl   (pc-struct-tbl pc)))
    (derive-type expr (list symtab) '() struct-tbl cell-info)
    )
  )
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define (m3-format-designator pc designator)
  ;; actually, we need to look up the designator to know
  ;; whether it is
  ;;
  ;; (1) a block local (which is just declared in a VAR in the block) or
  ;;
  ;; (2) a process local (shared across blocks) or
  ;;
  ;; (3) a parallel-loop dummy (which is accessed via a pointer from the block
  ;;     closure)
  ;;
  ;; (each of which has a different access method)

  (dis "m3-format-designator : " designator dnl)

  (cond ((ident? designator) (m3-format-varid pc (cadr designator)))

        ((array-access? designator)
         (sa (m3-format-designator pc (array-accessee designator))
             "[" (m3-compile-native-value pc (array-accessor designator)) "]"
             )
         )

        ;; need to add struct here

        ((member-access? designator)
         (let ((accessor (member-accesser designator)))
           (sa (m3-format-designator pc (member-accessee designator))
               "."
               (m3-ident (if (string? accessor)
                             (string->symbol accessor)
                             accessor)))))
        
        ;; CHP-3: array-slice → SUBARRAY(base, lo, hi-lo+1)
        ((and (pair? designator) (eq? (car designator) 'array-slice))
         (let ((base (m3-format-designator pc (cadr designator)))
               (lo   (m3-compile-native-value pc (caddr designator)))
               (hi   (m3-compile-native-value pc (cadddr designator))))
           (sa "SUBARRAY(" base ", " lo ", " hi " - " lo " + 1)")))

        ;; CHP-3: bare integer literal in array-assign RHS context
        ((and (chp3-mode?) (number? designator))
         (number->string designator))

        (else (error "m3-format-designator : not yet"))))

(define (m3-format-varid pc id)
  ;; given an id (as part of a designator) in Scheme,
  ;; generate a correctly formatted reference for it for the
  ;; compiled program, from within a block procedure

  (let ((the-scopes (pc-scopes pc)))
    (case (the-scopes 'retrieve id)
      ((*hash-table-search-failed*) (error "unknown id : " id))

      ((port)           (string-append "frame." (m3-ident id)))

      ((process)        (string-append "frame." (m3-ident id)))

      ((block)
       ;; In procedure codegen mode, redirect the return-value
       ;; variable to the _result-suffixed name so that the
       ;; PROCEDURE name is not shadowed by the local VAR.
       (if (and *procedure-return-name*
                (eq? id *procedure-return-name*))
           (m3-ident *procedure-return-result*)
           (m3-ident id)))

      ((parallel-dummy) ;; this is sketchy
       (string-append "cl." (m3-ident id)))

      (else (error))
      )
    )
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; integer types --
;;
;; these have a whole host of representations!
;;
;; narrow types are fundamentally INTEGERs (64 bits wide)
;; and the operations distinguish between Word.T and INTEGER.
;; This only really matters for integers exactly 64 bits wide.
;;
;; The present version of the compiler simplifies things a little bit
;; by representing unsigned 64-bit integers as wide integers, rather
;; than special-casing this specific type to be represented by an
;; INTEGER in memory (that's the way that the Word interface does it).
;;
;; So for native types, we have:
;;
;; narrow uint (0..63)
;; narrow sint (0..64)
;;
;; sint(64) is somewhat special, as it is just Modula-3's INTEGER type.
;; The other types are all represented as Modula-3 integer subranges.
;;
;; Wider integers than 64 bits are stored as dynamic integers, see below.
;; Assignments are range-checked and truncated as needed.
;;
;; wide uint (64..??)
;; wide sint (65..??)
;;
;; Finally, there are dynamic integers, which are stored as instances
;; of Mpz.T (GNU MP mpz_t C type wrapper).  These are not
;; range-checked or truncated when assigned, since they are specified
;; to grow without bound.
;;
;; dynamic int (0 .. +inf)
;;
;; The routines below classify the above types as either:
;;
;; 'native
;; 'wide
;; 'dynamic
;; 
;; Actual operations are the same between 'wide and 'dynamic ; what differs
;; is assginments with 'wide as lvalue.
;;
;; There's a further subtlety that's not fully captured by the
;; compiler: The widths of integers come from two sources: either an
;; integer variable is declared to be a specific width by the user, OR
;; the integer variable's width is inferred through interval arithmetic
;; (see interval.scm).  In the former case, it can happen that the compiled
;; code assigns a wider result to the narrow variable, and truncation is
;; to happen as per standard CSP rules (derived from C)---so masking is
;; part of the assignment operation.  But in the latter case, the width is
;; known in advance, and masking is not necessary---if masking is ever
;; necessary that is because of a bug in this compiler.  (So we could
;; use an assertion instead.)  I don't think we distinguish adequately
;; between the two cases, unfortunately.
;;

(define (m3-sint-type? t)
  (and (integer-type? t) (eq? (caddr t) #t)))

(define (m3-uint-type? t)
  (and (integer-type? t) (not (eq? (caddr t) #t))
       (or (bigint? (cadddr t)) (and (number? (cadddr t)) (integer? (cadddr t))))))

(define (m3-dynamic-int-type? t)

  ;; this is really not quite right.  Anything wider than 63 bits
  ;; s.b. dynamic. (for the purposes this procedure is used.. need to
  ;; check on that)

  ;; also.. do the uses want the "stripped" type or the array type?
  
  (or
   (and (integer-type? t)
        ;;(not (caddr t))  ;; would be sint  ;; can have signed big ints from CAST
        (let ((w (cadddr t)))
          (if (chp3-mode?)
              ;; CHP-3: plain-number widths are concrete, not dynamic.
              ;; Only empty/null widths are truly unbounded (DynamicInt).
              (not (or (bigint? w)
                       (and (number? w) (integer? w) (> w 0))))
              ;; FCSP: original behavior (bigint widths are concrete)
              (not (bigint? w)))))
   (and (array-type? t)
        (m3-dynamic-int-type? (array-elemtype t)))
   );;ro
  )

(define (m3-int-type-width t)
  (if (m3-dynamic-int-type? t) (error) (cadddr t)))

(define (m3-natively-representable-type? t)
  ;; if a type is "narrow", we can do regular math on it

  ;; this means that the bit pattern matches the bit pattern of
  ;; a Modula-3 INTEGER, and that the operations do too

  ;; hmm there will be a very special case for operands that are
  ;; unsigned and exactly 64 bits wide.  Actually, we can represent
  ;; those as fixed wide integers, only exactly one word wide.
  ;; But for now, we don't do that!
  
  (and (integer-type? t)
       (not (m3-dynamic-int-type? t))
       (or (and (m3-sint-type? t)
                (<= (m3-int-type-width t) *target-word-size*))
           (and (m3-uint-type? t)
                (<= (m3-int-type-width t) (- *target-word-size* 1))))) ;; hmm.
  )

(define (m3-wide-int-type? t)
  (and (integer-type? t)
       (not (m3-dynamic-int-type?            t))
       (not (m3-natively-representable-type? t))
       );;dna
  )

(define (m3-compile-scalar-int-assign pc stmt)
  (dis "m3-compile-scalar-int-assign : " stmt dnl)
  (let* ((lhs (get-assign-lhs stmt))
         (lty (declared-type pc lhs))
         (rhs (get-assign-rhs stmt))
         )
    (dis "m3-compile-scalar-int-assign : lhs : " lhs dnl)
    (dis "m3-compile-scalar-int-assign : lty : " lty dnl)
    (dis "m3-compile-scalar-int-assign : rhs : " rhs dnl)

    (if (recv-expression? rhs) ;; special case
        (m3-compile-recv pc `(recv ,(cadr rhs) ,lhs))


        (cond ((m3-natively-representable-type? lty)
               (m3-compile-native-int-assign  pc stmt))
              
              ((m3-dynamic-int-type? lty)
               (m3-compile-dynamic-int-assign pc stmt))
              
              ((m3-wide-int-type? lty) ;; this may work because it re-checks type
               (m3-compile-dynamic-int-assign pc stmt))
              
              (else
               (error "m3-compile-scalar-int-assign: unhandled type: " lty " for stmt: " stmt)))
        )
    )
  )

(define (operand-type pc expr)
  (if (literal? expr)
      (let ((lt (literal-type expr)))
        (if (integer-type? lt)
            (get-smallest-type (list expr expr))
            lt))
      (declared-type pc expr)))

(define (classify-expr-type pc expr)
  (let* ((ty (operand-type pc expr))
         (res (cond ((m3-natively-representable-type? ty) 'native)
                    ((m3-dynamic-int-type? ty)            'dynamic)
                    ((integer-type? ty)                   'wide)
                    ;; CHP-3: boolean types are native (0/1 fits in INTEGER)
                    ((and (pair? ty) (eq? (car ty) 'boolean)) 'native)
                    ;; CHP-3: struct types are native (typed channel carries record)
                    ((struct-type? ty) 'native)
                    (else (error "not an integer : " expr))
                    )
              )
         )
    (dis "classify-expr-type : " expr " -> " res dnl)
    res
    )
  )

(define (classify-operand-type pc ty)
  (let* (
         (res (cond ((m3-natively-representable-type? ty) 'native)
                    ((m3-dynamic-int-type? ty)            'dynamic)
                    ((integer-type? ty)                   'wide)
                    ;; CHP-3: boolean types are native (0/1 fits in INTEGER)
                    ((and (pair? ty) (eq? (car ty) 'boolean)) 'native)
                    ;; CHP-3: struct types are native (typed channel carries record)
                    ((struct-type? ty) 'native)
                    (else (error "not an integer : " ty))
                    )
              )
         )
    (dis "classify-operand-type : " ty " -> " res dnl)
    res
    )
  )

(define (max-type . x)
  (cond ((member 'dynamic x) 'dynamic)
        ((member 'wide    x) 'wide)
        (else (car x))))

(define (get-m3-int-intf t)
  (case t
    ((dynamic) "DynamicInt")
    ((wide)    "DynamicInt")
    ((native)  "NativeInt")
    (else (error "get-m3-int-intf : " t))
    )
  )

(define (m3-compile-convert-type from to m3scratch arg)
  (if (eq? from to)
      arg
      
      (sa (get-m3-int-intf to) ".Convert" (get-m3-int-intf from)
          "("
          (sa m3scratch ", ") 
          arg
          ")"
          )
      )
  )

(define (format-int-literal pc cat x)
  (case cat
    ((native)
     (Fmt.Int x 10))

    ((dynamic wide)
     (make-dynamic-constant! pc x))

    (else (error "format-int-literal: unexpected cat: " cat " x: " x))
    )
  )

(define (m3-force-type pc cat m3scratch x)
  (cond
   ;; CHP-3: boolean literals folded by cspc → convert to 0/1
   ((boolean? x)
    (if x (if (chp3-mode?) "1" "-1") "0"))
   ((literal? x)
    (format-int-literal pc cat x))
   (else
    (let ((x-category (classify-expr-type pc x)))
      (m3-compile-convert-type x-category
                               cat
                               m3scratch
                                 (m3-format-designator pc x)
                                 )))))

(define m3-binary-infix-ops '(+ / % * -
                                div mod
                                )
  )

(define m3-binary-word-ops '(& ^ | ;;|
                               )
  )

(define (m3-map-word-op op)
  (case op
    ((&) "Word.And")
    ((|) "Word.Or") ;;|))
    ((^) "Word.Xor")
    )
  )
(define (m3-map-symbol-op op)
  (case op
    ((/) "DIV")
    ((%) "MOD")
    ;; CHP-3 floored division/remainder — M3's DIV/MOD are natively floored
    ((div) "DIV")
    ((mod) "MOD")
    ((+) "+")
    ((*) "*")
    ((-) "-")
    )
  )

(define (m3-map-named-op op)
  (case op
    ((&)    "And")
    ((^)    "Xor")
    ((<<)   "Shl")
    ((**)   "Pow")
    ((|) ;; |)
            "Or")
    (else (error "m3-map-named-op : " op))
    );; esac
  )

(define (shift-op? op) (member op '(>> <<)))

(define m3-unary-ops '(-))

;; CHP-3: comparison operators in value context (from b2i inlining).
;; Comparisons produce 0 or 1 via ORD(a op b).
(define m3-binary-cmp-ops '(< > <= >= == !=))

(define (m3-map-cmp-op op)
  (case op
    ((<) "<")
    ((>) ">")
    ((<=) "<=")
    ((>=) ">=")
    ((==) "=")
    ((!=) "#")
    ))

(define (m3-compile-native-binop cat builder op a-arg b-arg)
  (dis "m3-compile-native-binop : " cat " " op " " a-arg " " b-arg dnl)
  (cond ;; CHP-3: comparison operators → ORD(a op b)
        ;; For native integers: ORD(a < b) etc.
        ;; For dynamic (Mpz): ORD(Mpz.cmp(a, b) < 0) etc.
        ((and (member op m3-binary-cmp-ops) (eq? 'native cat))
         (builder (sa "ORD( " a-arg " " (m3-map-cmp-op op) " " b-arg " )")))
        ((and (member op m3-binary-cmp-ops) (not (eq? 'native cat)))
         (builder (sa "ORD( Mpz.cmp( " a-arg " , " b-arg " ) " (m3-map-cmp-op op) " 0 )")))

        ((and (eq? 'native cat) (member op m3-binary-infix-ops))
         (builder (sa "( " a-arg " " (m3-map-symbol-op op) " " b-arg " )")))
        
        ((and (eq? 'native cat) (eq? '>> op))
         (builder (sa "Word.Shift( " a-arg " , -( " b-arg " ) )")))

        ((and (eq? 'native cat) (eq? '<< op))
         (builder (sa "Word.Shift( " a-arg " , " b-arg " )")))

        ((and (eq? 'native cat) (member op m3-binary-word-ops))
         (builder (sa (m3-map-word-op op) "( " a-arg " , " b-arg " )")))
        
        (else (sa (m3-mpz-op op)
                  (sa "( " (m3-scratch-prefix) "c , ")
                  a-arg " , " b-arg
                  " ); " (builder (sa "Mpz.ToInteger(" (m3-scratch-prefix) "c)")) ))
        )
  )

(define (m3-compile-typed-binop pc builder op a b)
  ;; native only
  (dis "m3-compile-typed-binop : <- (" op " " a " " b ")" dnl)
  (let* ((op-type
          (max-type 'native
                    (classify-expr-type pc a)
                    (classify-expr-type pc b)))
         (opx
          (m3-compile-native-binop op-type
                                   builder
                                   op
                                   (m3-force-type pc op-type (sa (m3-scratch-prefix) "a") a)
                                   (m3-force-type pc op-type (sa (m3-scratch-prefix) "b") b))))
    opx
    )
  )

(define (m3-compile-native-unop cat builder op a-arg)
  (cond ((member op m3-unary-ops)
         (builder (sa "( " (m3-map-symbol-op op) " " a-arg " )")))
        ;; Bitwise NOT for native integer operands.  FCSP's unary ~
        ;; (csp.tex §Unary ~) is polymorphic: on integers it is the
        ;; bitwise inversion interpreted as a two's-complement number.
        ;; The parser (csp/cspparse/src/cspParseExt.e:542) emits `(not x)`
        ;; for the `~` token, so this unop table entry serves both
        ;; cspc's own `~x` and cast3c-adapter's (bit-not x) lowering.
        ;; Word.Not(x) flips all 64 bits; the caller's `builder` wraps
        ;; the result in Word.And(_, UIntN.Mask) when the target width
        ;; is narrower, which handles the "bits discarded" clause of
        ;; the FCSP two's-complement semantics.
        ((eq? op 'not)
         (builder (sa "Word.Not( " a-arg " )")))
        (else (sa (m3-mpz-op op) (sa "( " (m3-scratch-prefix) "c , ")
                   a-arg " ); " (builder (sa "Mpz.ToInteger(" (m3-scratch-prefix) "c)"))))
        )
  )

(define (m3-compile-typed-unop pc builder op a)
  ;; native only
  (dis "m3-compile-typed-unop : <- (" op " " a ")" dnl)
  (let* ((op-type (max-type 'native (classify-expr-type pc a)))
         (opx     (m3-compile-native-unop op-type
                                          builder
                                          op
                                          (m3-force-type pc op-type (sa (m3-scratch-prefix) "a") a))))
    opx
    )
  )

;; Compile a bit-extraction node: (bits expr lo hi)
;; Generates: Word.And(Word.Shift(expr, -lo), 2^(hi-lo+1)-1)
(define (m3-compile-native-bits pc rhs)
  (let* ((inner (get-bits-expr rhs))
         (lo    (get-bits-min rhs))
         (hi    (get-bits-max rhs))
         (width (+ (- hi lo) 1))
         (mask  (- (arithmetic-shift 1 width) 1))
         (inner-str (m3-force-type pc 'native (sa (m3-scratch-prefix) "a") inner)))
    (if (= lo 0)
        ;; No shift needed — just mask
        (sa "Word.And( " inner-str " , " (number->string mask) " )")
        (sa "Word.And( Word.Shift( " inner-str " , -"
            (number->string lo) " ) , " (number->string mask) " )"))))

(define (m3-compile-native-int-assign pc x)
  (dis "m3-compile-native-int-assign : x : " x dnl)
  ;; assign when lhs is native
  (let* ((lhs (get-assign-lhs x))
         (rhs (get-assign-rhs x))
    
         (ass-rng  (assignment-range (make-ass x) (pc-port-tbl pc)))

         (des      (get-designator-id lhs))
;;         (tgt-type ((pc-symtab pc) 'retrieve des))
         (tgt-type (declared-type pc lhs))
         (tgt-rng  (get-type-range tgt-type))
                  
         (in-range (range-contains? tgt-rng ass-rng))

         ;; CHP-3: after boolean normalization, formerly-boolean
         ;; variables are UInt1 (1-bit).  Word.Not on these produces
         ;; a full-width result that MUST be masked.  Force mask for
         ;; narrow targets when the RHS is a unary 'not expression.
         (force-mask (and (chp3-mode?)
                          (unary-expr? rhs)
                          (eq? (car rhs) 'not)))

         (comp-lhs
          (sa (m3-format-designator pc lhs) " := "))

         ;; CHP-3: checked-type range lookup.  cspc widens types and
         ;; strips ranges, so we use the side table populated by the
         ;; lowering pass (cast3c-rangecheck.scm) which preserves
         ;; the original CHP-3 type with its range constraints.
         (checked-ranges
          (and (chp3-mode?)
               (ident? lhs)
               (let* ((var-name (symbol->string (cadr lhs)))
                      (orig-ty (cast3c-lookup-proc-var-type var-name)))
                 (and orig-ty
                      (pair? orig-ty)
                      (eq? (car orig-ty) 'integer)
                      (>= (length orig-ty) 5)
                      (let ((ranges (car (cddddr orig-ty))))
                        (and (pair? ranges)
                             (number? (car ranges))
                             (number? (cadr ranges))
                             ranges))))))

         (builder
          (lambda(rhs)
            (if (and in-range (not force-mask))
                (sa comp-lhs rhs)
                (sa comp-lhs (m3-mask-native-assign tgt-type rhs))
                )))

         
         (result
          (cond ((or
                  (ident? rhs)
                  (member-access? rhs)
                  (array-access? rhs))
                 (builder (m3-force-type pc 'native (sa (m3-scratch-prefix) "a") rhs)))
        
                ((bigint? rhs)
                 (builder (number->string rhs 10)))

                ;; Scheme #t/#f boolean literals: fold-constants evaluates
                ;; constant && / || to bare #t/#f.  Both modes need to handle
                ;; this (FCSP equal_46_C has `x = (&& 2 1)` → x := #t).
                ;;
                ;; FCSP: true → -1  (csp.tex §Boolean, line 716)
                ;; CHP-3: true → 1  (cast3c adapter convention)
                ;;
                ;; Per MODE ISOLATION PRINCIPLE (cast3/AGENTS.md): same entry
                ;; point, different integer mapping per language mode.
                ((boolean? rhs)
                 (builder (if rhs
                              (if (chp3-mode?) "1" "-1")
                              "0")))

                ((binary-expr? rhs)
                 (m3-compile-typed-binop pc
                                         builder
                                         (car rhs)
                                         (cadr rhs)
                                         (caddr rhs)
                                         ))

                ((unary-expr? rhs)
                 (m3-compile-typed-unop pc
                                        builder
                                        (car rhs)
                                        (cadr rhs)))

                ((bits? rhs)
                 (builder (m3-compile-native-bits pc rhs)))

                ;; CHP-3: regular Scheme integers (from pack/unpack
                ;; bit masks and constant folding)
                ((and (number? rhs) (integer? rhs))
                 (builder (number->string rhs)))

                ;; Non-integer numbers from constant folding (e.g. 0.5
                ;; from / when it doesn't go through big/).  Truncate
                ;; since all CHP-3/FCSP arithmetic is integer.
                ((number? rhs)
                 (builder (number->string
                           (inexact->exact (truncate rhs)))))

                ;; Type expression in value position (from adapter
                ;; conversion artifact) — treat as 0
                ((and (pair? rhs) (eq? (car rhs) 'integer))
                 (builder "0"))

                (else (error "m3-compile-native-int-assign: " rhs))
                );;dnoc
          )
         )

    (dis "m3-compile-native-int-assign : x        : " x dnl)
    (dis "m3-compile-native-int-assign : ass-rng  : " ass-rng dnl)
    (dis "m3-compile-native-int-assign : in-range : " in-range dnl)
    (dis "m3-compile-native-int-assign : result   : " result dnl)

    ;; CHP-3: append range check for checked types (nat[lo..hi], int[lo..hi]).
    ;; This runs AFTER the assignment, checking the actual value.
    (if checked-ranges
        (let ((lo (car checked-ranges))
              (hi (cadr checked-ranges))
              (lhs-txt (m3-format-designator pc lhs)))
          (sa "BEGIN " result ";" dnl
              "IF " lhs-txt " < " (number->string lo)
              " OR " lhs-txt " > " (number->string hi) " THEN" dnl
              "  Debug.Error(\"Range error: \" & Fmt.Int("
              lhs-txt ") & \" not in "
              (number->string lo) ".." (number->string hi) "\")" dnl
              "END END"))
        result)

    );;*tel
  )

(define (make-ass ass-stmt)
  (let* ((tgt     (get-designator-id (get-assign-lhs ass-stmt)))
         (an-ass  (car (*the-ass-tbl* 'retrieve tgt))))
    `(,ass-stmt ,(cadr an-ass) ,(caddr an-ass) ,(cadddr an-ass))))

(define dynamic-constant-count 0)

(define (make-dynamic-constant! pc bigint)
  (let ((nam
         (M3Ident.Escape (sa "constant"
                             (let ((id dynamic-constant-count))
                               (set! dynamic-constant-count
                                     (+ 1 dynamic-constant-count))
                               id)))))
    ((pc-constants pc) 'update-entry! nam bigint)
    nam
    )
  )

(define (m3-mpz-op op)
  (case op
    ;; binary ops:
    ((+)    "Mpz.add")
    ((-)    "Mpz.sub")
    ((*)    "Mpz.mul")
    ((/)    "DynamicInt.Quotient")
    ((%)    "DynamicInt.Remainder")
    ;; CHP-3 floored division/remainder — div-by-zero is checked runtime error
    ((div) "DynamicInt.FlooredQuotient")
    ((mod) "DynamicInt.FlooredRemainder")
    ((&)    "Mpz.and")
    ((|)    "Mpz.ior") ;|))
    ((^)    "Mpz.xor")
    ((**)   "Mpz.pow")
    ((<<)   "Mpz.ShiftMpz")
    ((>>)   "Mpz.ShiftNegMpz")

    ;; unary ops:
    ((uneg) "Mpz.neg")
    ((~)    "Mpz.com")
    (else (error))
    )
  )

(define (test-mpz op a b)
  (let ((ma (Mpz.New))
        (mb (Mpz.New))
        (mc (Mpz.New))
        (mpz-op (eval (string->symbol (m3-mpz-op op)))))
    
    (Mpz.init_set_si ma a)
    (Mpz.init_set_si mb b)

    (mpz-op mc ma mb)
    (Mpz.Format mc 'Decimal)
    )
  )

(define (dynamic-type-expr? pc expr)
  (eq? 'dynamic (classify-expr-type pc expr)))

;; wide expressions are represented as dynamic but have a specific bit width
(define (wide-type-expr? pc expr) 
  (eq? 'wide (classify-expr-type pc expr)))

(define (native-type-expr? pc expr)
  (eq? 'native (classify-expr-type pc expr)))

(define (m3-set-dynamic-value pc m3id expr)
  (cond ((bigint? expr)
         (sa "Mpz.set(" m3id ", " (make-dynamic-constant! pc expr) ")"))

        ;; Scheme #t/#f boolean literals: both modes handle them.
        ;; FCSP: true → -1; CHP-3: true → 1.
        ;; Per MODE ISOLATION PRINCIPLE (cast3/AGENTS.md).
        ((boolean? expr)
         (sa "Mpz.set_si(" m3id ", "
             (if expr (if (chp3-mode?) "1" "-1") "0")
             ")"))

        ((and (ident? expr) (dynamic-type-expr? pc expr)) #f)

        ((and (ident? expr) (wide-type-expr? pc expr)) #f)

        ((and (ident? expr) (native-type-expr? pc expr))
         (sa "Mpz.set_si(" m3id ", " (m3-format-designator pc expr) ")")
         )

        (else (error "can't set dynamic value : " m3id " <- " expr))
        )
  )

(define (m3-compile-dynamic-binop lhs pc mpz-op a b)
  (let* ((a-stmt (m3-set-dynamic-value pc (sa (m3-scratch-prefix) "a") a))
         (b-stmt (m3-set-dynamic-value pc (sa (m3-scratch-prefix) "b") b))
         (res
          (sa (if a-stmt (sa a-stmt "; ") "")
              (if b-stmt (sa b-stmt "; ") "")
              mpz-op
              "("
              lhs
              " , "
              (if a-stmt (sa (m3-scratch-prefix) "a") (m3-format-designator pc a))
              " , "
              (if b-stmt (sa (m3-scratch-prefix) "b") (m3-format-designator pc b))
              ")"
              ))
         )

    (dis "m3-compile-dynamic-binop : " res dnl)
;;    (error)
    
    res
    )      
  )

(define (m3-compile-dynamic-unop lhs pc mpz-op a)
  (let* ((a-stmt (m3-set-dynamic-value pc (sa (m3-scratch-prefix) "a") a))
         (res
          (sa (if a-stmt (sa a-stmt "; ") "")
              mpz-op
              "("
              lhs
              " , "
              (if a-stmt (sa (m3-scratch-prefix) "a") (m3-format-designator pc a))
              ")"
              ))
         )

    (dis "m3-compile-dynamic-unop : " res dnl)
;;    (error)
    
    res
    )      
  )

(define (m3-compile-dynamic-int-assign pc x)
  (dis "m3-compile-dynamic-int-assign : x : " x dnl)
  (let* ((lhs      (get-assign-lhs x))
         (rhs      (get-assign-rhs x))
         (comp-lhs (m3-format-designator pc lhs))
         (ass-rng  (assignment-range (make-ass x) (pc-port-tbl pc)))

         (des      (get-designator-id lhs))
;;         (tgt-type ((pc-symtab pc) 'retrieve des))
         (tgt-type (declared-type pc lhs))
         (tgt-rng  (get-type-range tgt-type))
         (m3-type  (m3-map-decltype tgt-type))

         (code     (cond
                    ((bigint? rhs)
                     (sa "Mpz.set(" comp-lhs ", " (make-dynamic-constant! pc rhs) ")")
                     )
                    
                    ((or (ident? rhs)
                         (member-access? rhs)
                         (array-access? rhs))
                     (sa "Mpz.set(" comp-lhs ", " (m3-force-type pc 'dynamic (sa (m3-scratch-prefix) "a") rhs) ")")
                     )
                    
                    ((binary-expr? rhs)
                     (m3-compile-dynamic-binop
                      comp-lhs pc (m3-mpz-op (car rhs)) (cadr rhs) (caddr rhs))
                     )
                    
                    ((unary-expr? rhs)
                     (let* ((op     (car rhs))
                            (map-op (if (eq? '- op) 'uneg op))
                            (m3-op  (m3-mpz-op map-op))
                            )
                       (m3-compile-dynamic-unop comp-lhs pc m3-op (cadr rhs))
                       );;*tel
                     )

                    ;; Bit extraction: (bits expr lo hi)
                    ;; Convert to native bit ops, then assign into MPZ target.
                    ((bits? rhs)
                     (sa "Mpz.set_si(" comp-lhs ", "
                         (m3-compile-native-bits pc rhs) ")"))

                    ;; Non-integer number from constant folding (e.g. 0.5):
                    ;; truncate to integer.
                    ((number? rhs)
                     (sa "Mpz.set_si(" comp-lhs ", "
                         (number->string (inexact->exact (truncate rhs))) ")"))

                    (else (error "m3-compile-dynamic-int-assign : dunno RHS object : " rhs))
                    );;dnoc
                   )
                  
         (in-range (range-contains? tgt-rng ass-rng))

         ;; here we can add a call to push the result in range if it is wide
         ;; but not fully dynamic
         )

    (let ((final-result
           (cond
             (in-range code)
             ;; Unbounded DynamicInt: no ForceRange method.
             ;; For unsigned unbounded (nat): check >= 0.
             ;; For signed unbounded (int): no check needed.
             ((string=? m3-type "DynamicInt")
              (if (and (chp3-mode?)
                       (integer-type? tgt-type)
                       (not (eq? (caddr tgt-type) #t)))
                  (sa "BEGIN" dnl
                      code ";" dnl
                      "IF Mpz.cmp_si(" comp-lhs
                      ", 0) < 0 THEN <* ASSERT FALSE *> END" dnl
                      "END" dnl)
                  code))
             (else
              (sa "BEGIN" dnl
                  code ";" dnl
                  m3-type ".ForceRange(" comp-lhs " , " comp-lhs ")" dnl
                  "END" dnl)))))

      (dis "m3-compile-dynamic-int-assign : x        : " x dnl)
      (dis "m3-compile-dynamic-int-assign : in-range : " in-range dnl)
      (dis "m3-compile-dynamic-int-assign : final    : " final-result dnl)

      final-result
      )
    )
 )

(define (m3-initialize-array format-init name dimsarg dummy)
  ;;
  ;; name is the text name in m3 format
  ;; dims is the number of dimensions
  ;; dummy is the (symbol) prefix of the dummy
  ;; format-init takes one parameter, the name of the object to initialize
  ;;
  (let* ((dims (abs dimsarg))
         (dir  (if (= dims dimsarg) -1 1)))

    (let loop ((i 0)
               (what name)
               (index "")
               (indent "")
               (prefix "")
               (suffix "")
               )
      (cond ((= i dims) (sa prefix indent (format-init (sa name index)) suffix))
            
            (else
             (let ((frst (sa "FIRST(" what ")")))
               (loop
                (+ i 1)
                (sa what "[" frst "]")
                (sa index "[" (symbol->string dummy) i "]")
                (sa indent "  ")
                (sa prefix 
                    indent "FOR "(symbol->string dummy) i
                    (if (= dir 1)
                        (sa " :=  FIRST(" what ") TO LAST(" what ") DO"
                            dnl)
                        (sa " :=  LAST(" what ") TO FIRST(" what ") BY -1 DO"
                            dnl))
                    )
                (sa dnl indent "END"
                    suffix))
               );;tel
             );;esle
            );;dnoc
      );;tel
    );;tel
  )

(define (m3-compile-stringify-integer-value pc x)
  (if (bigint? x) ;; are the quotes right here?
      (sa "\"" (number->string x 10) "\"") 
  
      (let ((type (declared-type pc x)))
        (cond
         
         ((m3-natively-representable-type? type)
          (string-append
           "NativeInt.Format("
           (m3-compile-integer-value pc x)
           ", base := 10)"
           ))
         
         ((m3-dynamic-int-type? type)
          (string-append
           "DynamicInt.Format("
           (m3-compile-integer-value pc x)
           ", base := Mpz.FormatBase.Decimal)"
           ))
         
         (else
          (string-append
           "DynamicInt.Format("
           (m3-compile-integer-value pc x)
           ", base := Mpz.FormatBase.Decimal)"
           ))
         )
        )
      )
  )

(define (m3-compile-integer-value pc x)
  (define (err) (error "m3-compile-integer-value : can't map to integer : " x))
  
  (cond ((ident? x)  
         (let ((type (declared-type pc x)))
           (cond
            ((integer-type?  type)
             (m3-format-varid pc (cadr x)))

            (else (err))
            )
           )
         )

        (else (err))
        );;dnoc
  )

(define (+? x) (and (pair? x) (eq? '+ (car x))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; strings
;;

(define (m3-compile-string-expr pc x)
  (define (err) (error "m3-compile-string-expr : can't map to string : " x))
  
  (cond ((ident? x)  
         (let ((type (declared-type pc x)))
           (cond
            ((integer-type?  type)
             (m3-compile-stringify-integer-value pc x))

            ((string-type? type)
             (m3-format-varid pc (cadr x)))

            ;; CHP-3 mode: booleans are UInt1 integers, format directly.
            ;; FCSP mode: use CspBoolean.ToInteger wrapper.
            ((boolean-type? type)
             (if (chp3-mode?)
                 (sa "Fmt.Int(" (m3-format-varid pc (cadr x)) ")")
                 (sa "NativeInt.Format(CspBoolean.ToInteger("
                     (m3-format-varid pc (cadr x))
                     ") )")))

            (else (err))
            )
           )
         )

        ((or (array-access? x)
             (member-access? x))
         (m3-format-designator pc x))

        ((string? x) (stringify x))
        
        ;; CHP-3 mode: use Text.Cat for string concatenation;
        ;; FCSP mode: use CspString.Cat (existing behavior).
        ((+? x)      (string-append
                      (if (chp3-mode?) "Text.Cat( " "CspString.Cat( ")
                      (m3-compile-string-expr pc (cadr x))
                      " , "
                      (m3-compile-string-expr pc (caddr x))
                      " )"))

        ;; (string-conv expr base) — convert integer to string.
        ;; M3's Fmt.Int supports bases 2..16 only.
        ((and (pair? x) (eq? 'string-conv (car x)))
         (let ((val-expr (m3-compile-value pc 'x (cadr x)))
               (base     (caddr x)))
           (if (and (number? base) (> base 16))
               (error "string-conv: base " base " > 16 not supported by M3 Fmt.Int"))
           (if (and (number? base) (= base 10))
               (sa "Fmt.Int(" val-expr ")")
               (sa "Fmt.Int(" val-expr ", " (number->string base) ")"))))

        ((bigint? x)
;;         (error) ;; shouldnt happen...
         (sa "\"" (number->string x 10) "\""))

        (else (err))
        );;dnoc
  )

(define (boolean-value? pc x)
  (cond ((boolean? x) #t)
        ((literal? x) #f)
        ((boolean-type? (declared-type pc x)))
        (else #f)))

(define (string-value? pc x)
  (cond ((string? x) #t)
        ((literal? x) #f)
        ((string-type? (declared-type pc x)))
        (else #f)))

(define (integer-value? pc x)
  (cond ((bigint? x) #t)
        ((literal? x) #f)
        ((integer-type? (declared-type pc x)))
        (else #f)))

(define (m3-compile-value pc int-class x)
  (dis "m3-compile-value " int-class " x : " (stringify x) dnl)
  (cond ((string? x) (stringify x))

        ((and (bigint? x) (eq? int-class 'native))
         (m3-format-literal x 16))

        ((and (bigint? x) (eq? int-class 'dynamic))
         (make-dynamic-constant! pc x))

        ((and (boolean? x) x)        "TRUE")

        ((and (boolean? x) (not x)) "FALSE")

        ((designator? x) (m3-format-designator pc x))

        ;; CHP-3: comparison expressions in guard context → BOOLEAN
        ((and (chp3-mode?) (pair? x) (memq (car x) '(== != < > <= >=)))
         (let ((a (m3-compile-value pc 'native (cadr x)))
               (b (m3-compile-value pc 'native (caddr x)))
               (op (case (car x)
                     ((==) "=") ((!=) "#")
                     ((<) "<") ((>) ">")
                     ((<=) "<=") ((>=) ">="))))
           (sa "( " a " " op " " b " )")))

        ;; CHP-3: type tuple leaked into value context (#72)
        ;; This happens when enum-val nodes or unresolved types survive
        ;; to codegen.  Treat the type tuple as its default value (0).
        ((and (chp3-mode?) (pair? x) (eq? (car x) 'integer))
         "0")

        ;; CHP-3: regular integers (from pack/unpack bit masks)
        ((and (number? x) (integer? x) (eq? int-class 'native))
         (number->string x))

        ((and (number? x) (integer? x))
         (number->string x))

        (else (error "cannot compile value : " x))
        )
  )

(define (m3-compile-native-value pc x)
  ;; compile "x", an integer value, to something with native type
  (cond ((bigint? x)
         (m3-format-literal x 16))

        ((native-integer-value? pc x)
         (m3-format-designator pc x))

        ((dynamic-integer-value? pc x)
         (sa "Mpz.ToInteger(" (m3-format-designator pc x) ")" ))

        (else (error ("m3-compile-native-value : " x dnl)))
        );;dnoc
  )

(define (native-integer-value? pc x)
  (and (integer-value? pc x)
       (eq? 'native (classify-expr-type pc x))))

(define (dynamic-integer-value? pc x)
  (and (integer-value? pc x)
       (not (native-integer-value? pc x))))

(define (m3-compile-equals pc m3-lhs a b)
  ;; this is special, as operands can be boolean or integer

  (let* ((do-int (integer-value? pc a)))
    (cond (do-int ;; integer comparison
           (m3-compile-comparison pc m3-lhs "=" a b)
           
           );;tni-od
          
          (else   ;; not integer comparison, so boolean comparison

           (sa m3-lhs
               "( " (m3-compile-value pc 'x a)
               " = " (m3-compile-value pc 'x b)  " )" )
           );;esle
          );;dnoc
    );;*tel
  )

(define (m3-compile-comparison pc m3-lhs m3-cmp a b)
  ;; where cmp is one of '> '< '= '>= '<=

  (cond ;; Boolean operands: direct M3 comparison (no Mpz, no Word).
        ((and (designator? a) (boolean-type? (declared-type pc a))
              (designator? b) (boolean-type? (declared-type pc b)))
         (sa m3-lhs
             "( " (m3-format-designator pc a)
             " " m3-cmp " "
             (m3-format-designator pc b) " )"))

        ((forall (curry native-integer-value? pc) (list a b))
         ;; native int comparison
         (sa m3-lhs
             "( "  (m3-compile-value pc 'native a)
             " " m3-cmp " "
             (m3-compile-value pc 'native b) " )")
         )
        
        (else ;; do it dynamic
         
         (let* ((a-stmt (m3-set-dynamic-value pc (sa (m3-scratch-prefix) "a") a))
                
                (b-stmt (m3-set-dynamic-value pc (sa (m3-scratch-prefix) "b") b))
                
                (res
                 (sa (if a-stmt (sa a-stmt "; ") "")
                     (if b-stmt (sa b-stmt "; ") "")
                     m3-lhs
                     "(Mpz.cmp("
                     (if a-stmt (sa (m3-scratch-prefix) "a") (m3-format-designator pc a))
                     " , "
                     (if b-stmt (sa (m3-scratch-prefix) "b") (m3-format-designator pc b))
                     ") " m3-cmp "  0)"
                     ));;ser
                )
           res);;*tel
         );;esle
        );; dnoc
  )

(define (m3-compile-boolean-numeric-binop pc m3-lhs op a b)
  (let ((m3-cmp (caddr (assoc op *boolean-numeric-binops*))))
    (m3-compile-comparison pc m3-lhs m3-cmp a b)
    )
  )

(define (m3-compile-boolean-logical-binop pc m3-lhs op a b)
  (let ((av    (m3-compile-value pc 'x a))
        (bv    (m3-compile-value pc 'x b))
        (m3-op (caddr (assoc op *boolean-logical-binops*))))
    (sa m3-lhs "( (" av ") " m3-op " (" bv ") )")
    );;tel
  )

(define *boolean-binop-map*
  '(
    (!= numeric "#" )
    (<  numeric "<" )
    (>  numeric ">" )
    (>= numeric ">=")
    (<= numeric "<=")
    (&  logical "AND")
    (|  logical "OR") ;;|)
    (&& logical "AND")
    (|| logical "OR") ;;|)
    (^  logical "#")
    )
  )
  
(define *boolean-numeric-binops*
  (filter (compose (curry eq? 'numeric) cadr) *boolean-binop-map*)
  )

(define *boolean-logical-binops*
  (filter (compose (curry eq? 'logical) cadr) *boolean-binop-map*)
  )

;; note that CSP (oddly) does not allow != between booleans.

(define (m3-compile-boolean-assign pc lhs rhs)
  (dis "m3-compile-boolean-assign : lhs : " lhs dnl)
  (dis "m3-compile-boolean-assign : rhs : " rhs dnl)
  (let ((m3-lhs (sa (m3-format-designator pc lhs) " := ")))
    (cond ((boolean? rhs)
           (sa m3-lhs (if rhs "TRUE" "FALSE")))

          ((bigint? rhs)
           (sa m3-lhs (if (big= rhs *big0*) "FALSE" "TRUE")))
          
          ((or (ident? rhs) ;; should cover arrays and structs, too
               (array-access? rhs)
               (member-access? rhs))
           (sa m3-lhs (m3-format-designator pc rhs)))
          
          ((and (pair? rhs) (eq? (car rhs) 'not))
           (sa m3-lhs "(NOT ( " (m3-compile-value pc 'x (cadr rhs)) " ) )"))
          
          ((and (pair? rhs) (eq? (car rhs) '==))
           (m3-compile-equals pc m3-lhs (cadr rhs) (caddr rhs)))
          
          ((and (pair? rhs)
                (= 3 (length rhs))
                (member (car rhs) (map car *boolean-numeric-binops*)))
           (m3-compile-boolean-numeric-binop pc m3-lhs
                                             (car rhs) (cadr rhs) (caddr rhs)))
          
          ((and (pair? rhs)
                (= 3 (length rhs))
                (member (car rhs) (map car *boolean-logical-binops*)))
           (m3-compile-boolean-logical-binop pc m3-lhs
                                             (car rhs) (cadr rhs) (caddr rhs)))


          ((probe? rhs)
           (let* (
                  (port-des     (get-probe-port rhs)) ;; doesnt work for arrays/structs

         
                  (port-tbl     (pc-port-tbl pc))
                  (port-id      (get-designator-id port-des))
                  (port-def     (port-tbl 'retrieve port-id))
                  (port-dir     (get-port-def-dir port-def))

                  (m3probe-side (case port-dir
                                  ((in) "RecvProbe")
                                  ((out) "SendProbe")
                                  (else (error port-dir))))
                  
                  (port-type    (get-port-def-type port-def))
                  (port-typenam (m3-convert-port-type-scalar port-type))
                  
                  (m3-pname     (m3-format-designator pc port-des))
                  )

             (dis "port-id  : " port-id dnl)
             (dis "port-def : " port-def dnl)

             (sa m3-lhs port-typenam "." m3probe-side "(" m3-pname " , cl)")
             );;*tel             
           )
          
          ;; Type expression as value — treat as FALSE/0
          ((and (pair? rhs) (eq? (car rhs) 'integer))
           (sa m3-lhs "0"))
          (else (error "m3-compile-boolean-assign : don't understand " rhs))
        );;dnoc
    );;tel
  )

(define *rhs* #f)
(define *lhs* #f)
(define *lty* #f)

(define (m3-compile-pack-assign pc lhs lty rhs)
  (set! *rhs* rhs)
  (set! *lhs* lhs)
  (set! *lty* lty)
  (dis "m3-compile-pack-assign " lhs " := " rhs dnl)
  (let*((s     (caddr rhs))
        (sty   (declared-type pc s))
        (snm   (struct-type-name sty))
        (m3snm (m3-struct snm))
        (m3lhs (m3-format-designator pc lhs))
        (m3rhs (m3-format-designator pc s))

        (res
         (sa
          m3lhs " := 0" ";" dnl
          "      " m3lhs
          " := "
          m3snm "_pack_native("
          m3lhs ", "
          m3rhs
          ")"
          )
         )
        )

    (dis "m3-compile-pack-assign : res : " res dnl)
    res
    )
  )

(define (m3-compile-random-assign pc lhs lty rhs)
  (set! *rhs* rhs)
  (set! *lhs* lhs)
  (set! *lty* lty)
  (dis "m3-compile-random-assign " lhs " := " rhs dnl)
  (let*((lclass (classify-expr-type pc lhs))
        (b      (caddr rhs)) ;; # of bits requested
        (bclass (classify-expr-type pc b))
        (m3lhs  (m3-format-designator pc lhs))
        (m3lhs1 (if (eq? 'native lclass)
                    ""
                    (sa m3lhs ", ")))
                
        (m3b    (m3-force-type pc 'native (sa (m3-scratch-prefix) "a") b))

        
        (res
         (sa 
          "      " m3lhs
          " := "
          "CspIntrinsics.random_" (symbol->string lclass) "("
          m3lhs1 
          m3b
          ")"
          )
         )
        )

    (dis "m3-compile-random-assign : res : " res dnl)
    res
;;    (error)
    )  
  )

(define (m3-compile-readHexInts-assign pc lhs lty rhs)
  ;; rhs = (call-intrinsic readHexInts path maxN array)
  ;; lhs = count variable
  (dis "m3-compile-readHexInts-assign " lhs " := " rhs dnl)
  (let* ((path-expr (caddr rhs))
         (maxN-expr (cadddr rhs))
         (arr-expr  (car (cddddr rhs)))
         (m3-path   (if (string? path-expr)
                        (CitTextUtils.MakeM3Literal path-expr)
                        (m3-format-designator pc path-expr)))
         (m3-maxN   (m3-compile-value pc 'native maxN-expr))
         (m3-arr    (m3-format-designator pc arr-expr))
         (m3-lhs    (m3-format-designator pc lhs))
         ;; Determine element type of the array
         (arr-type  (declared-type pc arr-expr))
         (elem-type (if (array-type? arr-type) (caddr arr-type) arr-type))
         (elem-dyn  (m3-dynamic-int-type? elem-type))
         (lhs-dyn   (m3-dynamic-int-type? lty))
         ;; Generate appropriate assignment forms
         (copy-stmt (if elem-dyn
                        (sa "    Mpz.set_si(" m3-arr "[i_], hexArr_^[i_]);")
                        (sa "    " m3-arr "[i_] := hexArr_^[i_];")))
         (cnt-stmt  (if lhs-dyn
                        (sa "  Mpz.set_si(" m3-lhs ", NUMBER(hexArr_^));")
                        (sa "  " m3-lhs " := NUMBER(hexArr_^);"))))
    (sa "WITH hexArr_ = CspIntrinsics.readHexInts(" "frame" ", "
        m3-path ", " m3-maxN ") DO" dnl
        "  FOR i_ := 0 TO LAST(hexArr_^) DO" dnl
        copy-stmt dnl
        "  END;" dnl
        cnt-stmt dnl
        "END" dnl)))

(define (m3-compile-intrinsic-assign pc lhs lty rhs)
  (cond ((eq? 'pack (cadr rhs))
         (m3-compile-pack-assign pc lhs lty rhs))

        ((eq? 'random (cadr rhs))
         (m3-compile-random-assign pc lhs lty rhs))

        ((eq? 'readHexInts (cadr rhs))
         (m3-compile-readHexInts-assign pc lhs lty rhs))

        ((integer-type? lty)
         ;; if not pack or random we assume it returns a native int
         ;;
         ;; if LHS is integer, we need to ensure we can type-convert return
         ;; value
         
         (sa "WITH retval = " (m3-compile-intrinsic pc rhs) " DO" dnl
             
            (cond ((m3-dynamic-int-type? lty)
                   (sa
                    "  Mpz.set_ui(" (m3-format-designator pc lhs) " , retval)")
                   )
                  
                  ((native-type-expr? pc lhs)
                   
                   (sa "  " (m3-format-designator pc lhs) " := retval")
                   )
                  
                  (else (error "m3-compile-intrinsic-assign : don't know type " lty))
                  )
            dnl
            "END" dnl)
         )

        (else
         ;; not an integer, a simple assignment will do
         (sa (m3-format-designator pc lhs) " := "
             (m3-compile-intrinsic pc rhs)))
      );;dnoc
  )

(define (m3-compile-array-assign pc lhs rhs)
  (dis "m3-compile-array-assign " lhs " := " rhs dnl)
  (let* ((lty     (declared-type pc lhs))
         (lhs-des (m3-format-designator pc lhs))
         (rty     (declared-type pc rhs))
         (rhs-des (m3-format-designator pc rhs))
         (adims   (array-dims lty))
         )

    (dis "m3-compile-array-assign {" lty "} := {" rty "}" dnl)
    (dis "m3-compile-array-assign \"" lhs-des "\" := \"" rhs-des "\"" dnl)
    (dis "m3-compile-array-assign adims " adims dnl)
    (m3-initialize-array
     (lambda(txt)
       (m3-element-assignment lty rty
                             (CitTextUtils.ReplacePrefix txt rhs-des lhs-des)
                             txt)
       )
     rhs-des
     adims
     'array_assign
     )
    )
  )

(define (m3-element-assignment lty rty lhs-txt rhs-txt)
  (define (simple)
    (sa lhs-txt " := " rhs-txt)
    )

  ;; If lty is an array type, classify using the element type.
  ;; m3-compile-array-assign passes the full array type, not the element.
  (let ((ety (if (array-type? lty) (array-elemtype lty) lty)))
  (cond ((boolean-type? ety) (simple))
        ((string-type? ety) (simple))
        ((m3-natively-representable-type? ety) (simple))
        ((m3-dynamic-int-type? ety)
         (sa "Mpz.set( " lhs-txt " , " rhs-txt ")")
         )

        ((struct-type? ety)
         ;; In procedure mode, structs are represented as packed
         ;; integers — use direct assignment, not struct_assign.
         (if *procedure-codegen-mode*
             (simple)
             ;; CHP-3 with generated Type module: use Type.Copy
             ;; Otherwise: use inline struct_assign
             (let* ((snm (struct-type-name ety))
                    (use-type-mod? (and (chp3-mode?)
                                       (assoc (string-append "(structure #f "
                                                (if (symbol? snm) (symbol->string snm) "?") ")")
                                              *generated-type-modules*))))
               (if use-type-mod?
                   (let ((type-mod (string-append "struct_"
                                     (m3-safe-name (if (symbol? snm) (symbol->string snm) snm))
                                     "_Type")))
                     (sa type-mod ".Copy(" lhs-txt " , " rhs-txt ")"))
                   (let ((m3snm (m3-struct snm)))
                     (sa m3snm "_assign(" lhs-txt " , " rhs-txt ")")))))
         )

         (else (error "can't assign to array element " lhs-txt " of type " ety))
        ))
  )

(define (m3-compile-assign pc stmt)
  (dis "m3-compile-assign : " (stringify stmt) dnl)
  (let* ((lhs (get-assign-lhs stmt))
         (lty (declared-type pc lhs))
         (rhs (get-assign-rhs stmt)))

    (dis "m3-compile-assign : lhs : " lhs dnl)
    (dis "m3-compile-assign : lty : " lty dnl)
    (dis "m3-compile-assign : rhs : " (stringify rhs) dnl)

    (cond ;; CHP-3: proc-call as RHS → lhs := name(bindings, args...)
          ((proc-call? rhs)
           (let* ((name (cadr rhs))
                  (args (cddr rhs))
                  (name-sym (if (string? name) (string->symbol name) name))
                  (proc-name (m3-ident name-sym))
                  ;; Pass args as designators.  Type conversion is handled
                  ;; by cast3c-insert-proc-call-temps which inserts typed
                  ;; temporaries before the call.
                  (m3-args (map (lambda (a)
                                 (m3-format-designator pc a))
                                args))
                  ;; CHP-3: expand open-array args with NUMBER(actual)
                  (m3-args (m3-expand-open-array-args pc name-sym m3-args args))
                  ;; CHP-3: prepend frame and bindings as first actuals
                  (pfx (m3-scratch-prefix))
                  (all-args (if (chp3-mode?)
                                (cons "frame"
                                      (cons (sa "CastChpBindings.T { " pfx "a, " pfx "b, " pfx "c }")
                                            m3-args))
                                m3-args)))
             (sa (m3-format-designator pc lhs) " := "
                 proc-name "("
                 (let loop ((as all-args) (acc ""))
                   (if (null? as) acc
                       (loop (cdr as)
                             (if (string=? acc "")
                                 (car as)
                                 (string-append acc ", " (car as))))))
                 ")")))

          ;; CHP-3: real procedure call (not inlined)
          ((proc-call? rhs)
           (let* ((name (cadr rhs))
                  (args (cddr rhs))
                  (compiled-args (map (lambda (a) (m3-compile-v pc a)) args)))
             (sa (m3-format-designator pc lhs) " := "
                 name "("
                 (let loop ((as compiled-args) (acc ""))
                   (if (null? as) acc
                       (loop (cdr as)
                             (if (equal? acc "")
                                 (car as)
                                 (string-append acc ", " (car as))))))
                 ")")))

          ((call-intrinsic? rhs)
           (m3-compile-intrinsic-assign pc lhs lty rhs))
          
          ((boolean-type? lty)
           ;; value type, this is OK
           (m3-compile-boolean-assign pc lhs rhs))

          ((string-type? lty)
           ;; strings are immutable, so this is OK
           (sa (m3-format-designator pc lhs) " := "
               (m3-compile-string-expr pc rhs))
           )

          ((and (array-type? lty) (chp3-mode?) (literal? rhs))
           ;; CHP-3: whole-array initialization from a literal value.
           ;; Generate a FOR loop that assigns each element.
           (let* ((extent (cadr lty))    ;; (range lo hi)
                  (lo  (cadr  extent))
                  (hi  (caddr extent))
                  (ldes (m3-format-designator pc lhs))
                  (rval (m3-compile-value pc 'native rhs)))
             (sa "FOR _i := " (m3-format-literal lo 10)
                 " TO " (m3-format-literal hi 10) " DO "
                 ldes "[_i] := " rval " END")))

          ((array-type? lty)
           (m3-compile-array-assign pc lhs rhs))

          ((struct-type? lty)
           (let* ((snm    (struct-type-name lty))
                  (m3snm  (m3-struct snm)))
             (sa m3snm "_assign("
                 (m3-format-designator pc lhs)
                 " , "
                 (m3-format-designator pc rhs)
                 ")"))
           )

          ((integer-type? lty)
           (m3-compile-scalar-int-assign pc stmt))

          (else
           (error "m3-compile-assign: unhandled LHS type" lty)))
    )
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; goto 
;; 

(define (m3-compile-goto pc stmt)
  (dis "m3-compile-goto" dnl)

  (let* ((is-fork (and (not (null? (cddr stmt)))
                       (eq? 'fork (caddr stmt))))
         (is-join (and (not (null? (cddr stmt)))
                       (eq? 'join (caddr stmt))))
         )

    (cond (is-fork (m3-compile-fork-goto  pc stmt))
          (is-join (m3-compile-join-goto  pc stmt))
          (else    (m3-compile-plain-goto pc stmt))
          )
    )
  )

(define  (m3-compile-plain-goto pc stmt)
    (string-append "Scheduler.Release (cl.frame." (m3-ident (cadr stmt)) "_Cl);"
                   " RETURN TRUE")
    )

(define  (m3-compile-fork-goto pc stmt)
  (let* ((fork-counter (sa "frame."
                           (m3-ident (symbol-append 'fork-counter-
                                                    (cadr stmt)))))
         (counter-lhs  (sa "<*ASSERT " fork-counter " = 0*> "
                           fork-counter " := "))
         )
    (string-append "BEGIN "  counter-lhs

                   "Scheduler.ReleaseFork(frame."
                   (m3-ident (cadr stmt)) "_Cl);"
                   " RETURN TRUE END")
    )
  )

(define  (m3-compile-join-goto pc stmt)
  (let* ((fork-counter (sa "frame."
                           (m3-ident (symbol-append 'fork-counter-
                                                    (cadddr stmt)))))
         (counter-lhs  (sa "<*ASSERT " fork-counter " # 0*> "
                           "DEC(" fork-counter ")"))
         )
    (string-append counter-lhs ";" dnl
                   "IF " fork-counter " = 0 THEN " dnl
                   "Scheduler.Release(cl.frame."
                   (m3-ident (cadr stmt)) "_Cl) " dnl
                   " END;" dnl
                   " RETURN TRUE")
    )
  )

(define (get-port-def-type pdef) (cadddr pdef))
(define (get-port-def-dir pdef) (caddr pdef))

(define (m3-boolchan-port? port-type)
  ;; Detect standard.channel.bool (peel array layers).
  (let ((base (if (array? port-type) (caddr port-type) port-type)))
    (and (pair? base)
         (eq? 'channel (car base))
         (eq? 'standard.channel.bool (cadr base)))))

(define (m3-record-port? port-type)
  ;; Detect standard.channel.record (peel array layers).
  (let ((base (if (array? port-type) (caddr port-type) port-type)))
    (and (pair? base)
         (eq? 'channel (car base))
         (eq? 'standard.channel.record (cadr base)))))

(define *ss-rhs* #f)

(define (m3-compile-send pc stmt)
  (let* ((port-tbl     (pc-port-tbl pc))

         (port-des     (get-send-lhs stmt)) ;; doesnt work for arrays/structs
         (rhs          (get-send-rhs stmt))
         (port-id      (get-designator-id port-des))
         (port-def     (port-tbl 'retrieve port-id))
         (port-type    (get-port-def-type port-def))
         (port-typenam (m3-convert-port-type-scalar port-type))
         (copy-type    (m3-convert-port-ass-type port-type))
         (send-class   (classify-expr-type pc (get-send-rhs stmt)))

         (m3-pname     (m3-format-designator pc port-des))
         (port-class   (m3-convert-port-ass-category port-type))

         (literal      (literal? (get-send-rhs stmt)))
         (is-boolchan  (m3-boolchan-port? port-type))
         )

    (set! *ss-rhs* rhs)

    ;; CHP-3: all channels are Channel(Type). Just call .Send().
    ;; Value is already the right M3 type.
    (if (chp3-mode?)
        (sa "IF NOT " port-typenam ".Send( " m3-pname " , "
            (if literal
                (m3-compile-value pc 'native rhs)
                (m3-format-designator pc rhs))
            " , cl) THEN RETURN FALSE END")

    ;; FCSP: dispatch on channel type and value representation.
    (if literal
        (sa "IF NOT " port-typenam
            (let* ((ty    (operand-type pc rhs))
                   (int   (integer-type? ty))
                   (class (if int (classify-operand-type pc ty) #f)))
              (cond ((eq? class 'native)
                     (sa ".Send( " m3-pname ", "
                         (m3-compile-value pc 'native rhs)))

                    ((eq? class 'dynamic)
                     (sa ".Send( " m3-pname ", "
                         (m3-compile-value pc 'native rhs)))

                    ((boolean? rhs)
                     (if is-boolchan
                         (sa ".Send( " m3-pname ", "
                             (m3-compile-value pc 'x rhs))
                         (sa ".Send( " m3-pname ", ORD("
                             (m3-compile-value pc 'x rhs) ")")))

                    (else (error "can't send on channel: literal " rhs dnl))
                    );;dnoc
              );;*tel
            " , cl) THEN RETURN FALSE END"
            )

        ;; Variable send
        (sa "IF NOT " port-typenam ".Send( " m3-pname " , "
            (m3-format-designator pc rhs) " , cl ) THEN RETURN FALSE END"
            )
        ));;fi literal / chp3
  );;let*
)

(define *rs* #f)

(define (m3-compile-recv pc stmt)
  (dis "m3-compile-recv : " stmt dnl)
  (set! *rs* stmt)
  (let* (
         (port-des     (get-recv-lhs stmt)) ;; doesnt work for arrays/structs
         (rhs          (get-recv-rhs stmt))

         (port-tbl     (pc-port-tbl pc))
         (port-id      (get-designator-id port-des))
         (port-def     (port-tbl 'retrieve port-id))
         (port-type    (get-port-def-type port-def))
         (port-typenam (m3-convert-port-type-scalar port-type))
         (copy-type    (m3-convert-port-ass-type port-type))

         (m3-pname     (m3-format-designator pc port-des))
         (port-class   (m3-convert-port-ass-category port-type))
         )

    (begin ;; typed channel recv — no word-array conversion needed
    (define (null-rhs)
      ;; Discard recv: recv into a temporary of the element type
      (sa "VAR toRecv : " copy-type ".T; BEGIN " dnl
          "IF NOT "
          port-typenam ".Recv( " m3-pname " , toRecv , cl ) THEN RETURN FALSE END" dnl
          "END"))

    (define (nonnull-rhs)
      ;; Recv directly into the variable
      (sa "IF NOT " port-typenam ".Recv( " m3-pname " , "
          (m3-format-designator pc rhs) " , cl ) THEN RETURN FALSE END"))

    (if (null? rhs) (null-rhs) (nonnull-rhs))
    )
  )
  )

;; Bare proc-call at statement level: (proc-call name args...)
(define (m3-compile-proc-call pc stmt)
  (m3-compile-eval pc (list 'eval stmt)))

(define (m3-compile-eval pc stmt)
  (dis "m3-compile-eval : " stmt dnl)
  (let ((expr (cadr stmt)))
    ;; CHP-3: proc-call as statement → name(bindings, args...)
    (if (proc-call? expr)
        (let* ((name (cadr expr))
               (args (cddr expr))
               (name-sym (if (string? name) (string->symbol name) name))
               (proc-name (m3-ident name-sym))
               ;; Pass args as designators.
               (m3-args (map (lambda (a)
                               (m3-format-designator pc a))
                             args))
               ;; CHP-3: expand open-array args with NUMBER(actual)
               (m3-args (m3-expand-open-array-args pc name-sym m3-args args))
               ;; CHP-3: prepend frame and bindings as first actuals
               (pfx (m3-scratch-prefix))
               (all-args (if (chp3-mode?)
                             (cons "frame"
                                   (cons (sa "CastChpBindings.T { " pfx "a, " pfx "b, " pfx "c }")
                                         m3-args))
                             m3-args)))
          (sa proc-name "("
              (let loop ((as all-args) (acc ""))
                (if (null? as) acc
                    (loop (cdr as)
                          (if (string=? acc "")
                              (car as)
                              (string-append acc ", " (car as))))))
              ")"))
        ;; FCSP: call-intrinsic → EVAL intrinsic(...)
        (string-append "EVAL " (m3-compile-intrinsic pc expr)))))

(define (m3-compile-print-value pc x)
  ;; the rules for printing a value are different from
  ;; the rules for adding a value to a string
  (cond ((string? x) (stringify x))

        ((bigint? x)
         ;; CHP-3 mode: print decimal by default (not hex).
         ;; FCSP mode: print hex (existing behavior).
         (if (chp3-mode?)
             (sa "\"" (number->string x 10) "\"")
             (sa "\"0x" (number->string (abs x) 16) "\"")))

        ((and (boolean? x) x)
         ;; CHP-3 mode: true = 1; FCSP mode: true = -1
         (m3-compile-print-value pc (if (chp3-mode?) *big1* *bigm1*)))

        ((and (boolean? x) (not x)) (m3-compile-print-value pc *big0*))

        ;; if we get here, x is not a literal
        ;;
        ;; we can print variables of the following CSP types:
        ;; bool, string, int

        ;; string-conv expression in print context
        ((and (pair? x) (eq? 'string-conv (car x)))
         (m3-compile-string-expr pc x))

        ((boolean-value? pc x)
         ;; CHP-3 mode: booleans are UInt1, format as decimal.
         ;; FCSP mode: use CspBoolean.ToInteger, format as hex.
         (if (chp3-mode?)
             (sa "Fmt.Int(" (m3-format-designator pc x) ")")
             (sa "\"0x\" & NativeInt.Format(CspBoolean.ToInteger(" (m3-format-designator pc x) "), 16)"))
         )

        ((string-value? pc x)
         (m3-format-designator pc x)
         )
        
        ;; if we get here, x must be a number, and it is either native or
        ;; dynamic
        

        ((native-integer-value? pc x)
         ;; CHP-3 mode: print decimal; FCSP mode: print hex (existing).
         (if (chp3-mode?)
             (sa "Fmt.Int(" (m3-format-designator pc x) ")")
             (sa "\"0x\" & NativeInt.Format(" (m3-format-designator pc x) ", 16)")))

        ((dynamic-integer-value? pc x)
         ;; CHP-3 mode: print decimal; FCSP mode: print hex (existing).
         (if (chp3-mode?)
             (sa "DynamicInt.Format(" (m3-format-designator pc x) ")")
             (sa "\"0x\" & DynamicInt.FormatHexadecimal(" (m3-format-designator pc x) ")")))

        (else (error "cannot compile print-value : " x))
        )
  )

(define *ix* #f)
  
(define (m3-compile-intrinsic pc expr)
  (set! *ix* expr)
  (dis "m3-compile-intrinsic : " expr dnl)
  (if (not (call-intrinsic? expr)) (error "not an intrinsic : " expr))

  (let ((in-sym (cadr expr)))

    (case in-sym
      ((print)
       (sa "CspIntrinsics.print("
           "frame"
           ", "
           (m3-compile-print-value pc (caddr expr))
           ")")
       )

      ((assert)
       (let ((message
              (if (null? (cdddr expr))
                  (CitTextUtils.MakeM3Literal (stringify expr))
                  (m3-compile-print-value pc (cadddr expr)))))
         (sa "CspIntrinsics.assert("
             (m3-compile-value pc 'x (force-boolean (caddr expr)))
             ", "
             message
             ")")
         )
       )
           
      ((walltime simtime)
       (sa  "CspIntrinsics." (symbol->string in-sym) "("
            "frame"
            ")"))

      ((unpack)
       (let* ((lhs    (caddr expr))
              (rhs    (cadddr expr))
              (ty     (declared-type pc lhs))
              (snm    (struct-type-name ty))
              (m3snm  (m3-struct snm))
              (rhsstr (if (bigint? rhs)
                          (m3-format-literal rhs 16)
                          (m3-format-designator pc rhs)))
              )

         (sa m3snm "_unpack_native( " (m3-format-designator pc lhs) " , " rhsstr " )(*m3-compile-intrinsic*)" )
         )
       )

      ((string)
       ;; first convert base to native
       (let* ((val         (caddr expr))
              (base        (cadddr expr))
              (native-base (m3-compile-value pc 'native base)))
         (cond ((native-integer-value? pc val)
                (sa "CspIntrinsics.string_native(" "frame" ", "
                    (m3-compile-value pc 'native val) " , "
                    native-base
                    ")" )
                )

               ((dynamic-integer-value? pc val)
                (sa "CspIntrinsics.string_dynamic(" "frame" ", "
                    (m3-compile-value pc 'dynamic val) " , "
                    native-base
                    ")" )
                )

               (else (error)))
         );;*tel
       )

      ;; ord(x): for booleans, ORD(x) converts BOOLEAN → INTEGER.
      ;; For non-boolean enums, identity (already integers in cspc).
      ((ord)
       (let* ((arg (caddr expr))
              (ty  (operand-type pc arg)))
         (if (boolean-type? ty)
             (sa "ORD(" (m3-compile-value pc 'native arg) ")")
             (m3-compile-value pc 'native arg))))

      ;; val(x, T): for boolean target, VAL(x, BOOLEAN) converts
      ;; INTEGER → BOOLEAN.  For non-boolean, identity.
      ((val)
       (let* ((arg       (caddr expr))
              (target-ty (if (pair? (cdddr expr)) (cadddr expr) #f)))
         (if (and target-ty (val-target-boolean? target-ty))
             (sa "VAL(" (m3-compile-value pc 'native arg) ", BOOLEAN)")
             (m3-compile-value pc 'native arg))))

      ;; succ(x): for booleans, VAL(ORD(x) + 1, BOOLEAN) with
      ;; M3 bounds check.  For non-booleans, existing +1 arithmetic.
      ((succ)
       (let* ((arg (caddr expr))
              (ty  (operand-type pc arg)))
         (if (boolean-type? ty)
             (sa "VAL(ORD(" (m3-compile-value pc 'native arg) ") + 1, BOOLEAN)")
             (sa "(" (m3-compile-value pc 'native arg) " + 1)"))))

      ;; pred(x): for booleans, VAL(ORD(x) - 1, BOOLEAN) with
      ;; M3 bounds check.  For non-booleans, existing -1 arithmetic.
      ((pred)
       (let* ((arg (caddr expr))
              (ty  (operand-type pc arg)))
         (if (boolean-type? ty)
             (sa "VAL(ORD(" (m3-compile-value pc 'native arg) ") - 1, BOOLEAN)")
             (sa "(" (m3-compile-value pc 'native arg) " - 1)"))))

      ((abort)
       (sa "Process.Halt(\"abort\")"))

      ;; CHP-3 intrinsics: b2i (boolean→integer), i2b (integer→boolean)
      ((b2i)
       ;; b2i(expr): true→1, false→0.  In M3, ORD(BOOLEAN) gives 0/1.
       (let ((val (caddr expr)))
         (sa "ORD(" (m3-compile-value pc 'native val) ")")))

      ((i2b)
       ;; i2b(expr): 0→false, nonzero→true
       (let ((val (caddr expr)))
         (sa "(" (m3-compile-value pc 'native val) " # 0)")))

      ;; Ghost operations: erased at compile time.  Ghost expressions that
      ;; can fail (map_get on missing key, unwrap of none) compile to an
      ;; assert(false) that always aborts — the compiler does not track
      ;; ghost state, so it conservatively rejects all ghost-expression uses.
      ((map_get map_has unwrap is_some is_none ghost-seq-length ghost-set-card)
       (sa "CspIntrinsics.assert(FALSE, "
           (CitTextUtils.MakeM3Literal
            (string-append "ghost operation " (symbol->string in-sym)
                           " not available at runtime"))
           ")"))

      (else (error "unknown intrinsic : " expr))

      );;esac
    
    );;tel
  )

(define (m3-compile-sequence pc stmt)
  (define wx (Wx.New))

  (define (w . x) (Wx.PutText wx (apply string-append x)))

  (let ((writer  (suffix-writer (indent-writer w "  ") "")))
    (w "BEGIN" dnl)

    (map (curry m3-compile-write-stmt writer pc) (cdr stmt))
    (w "END" dnl)
    )

  (Wx.ToText wx)
  )

(define (m3-compile-skip pc skip) "BEGIN (*skip*) END"  )

(define (m3-compile-sequential-loop pc seqloop)

  (let* ((dummy (get-loop-dummy seqloop))
         (range (get-loop-range seqloop))
         (stmt  (get-loop-stmt  seqloop))
         (desig (m3-format-designator pc `(id, dummy)))
         (native (native-type-expr? pc `(id ,dummy)))
         )

    (define (compile-stmt)
      (define wx (Wx.New))
      
      (define (w . x) (Wx.PutText wx (apply string-append x)))
      
      (m3-compile-write-stmt w pc stmt)
      
      (Wx.ToText wx)
      )
    
    (if native
        (sa ;; native integer FOR loop
         "FOR " desig
         " := " (m3-compile-value pc 'native (cadr range))
         " TO " (m3-compile-value pc 'native (caddr range))
         " DO" dnl
         (compile-stmt) dnl
         "END" dnl
         )

        (sa ;; dynamic integer FOR loop
         "BEGIN(*sequential-loop*)  Mpz.set("
         desig
         "," (m3-compile-value pc 'dynamic (cadr range)) "); "
         " WHILE Mpz.cmp( " desig " , "
         (m3-compile-value pc 'dynamic (caddr range)) ") # 1 DO " dnl
         (compile-stmt) dnl
         "Mpz.add_ui(" desig " , " desig " , 1)" dnl
         "END(*WHILE*) END(*sequential-loop*)" dnl
         )

        )
    )
  )


(define (m3-compile-lock-unlock whch pc stmt)
  (let* (
         (ports        (cdr stmt))
         )

    (let loop ((p ports)
               (res (sa "BEGIN " dnl)))
    
        (if (null? p)
            (sa res "END" dnl)
            
              (loop (cdr p)
                    (sa res
                        (m3-compile-lock-unlock-port whch pc (car p)) ";" dnl)
                    )
              );;fi
        );;tel
    );;*tel
  )

(define *pd* #f)

(define (m3-compile-lock-unlock-port whch pc id)
  (dis "m3-compile-lock-unlock-port : whch : " whch dnl)
  (dis "m3-compile-lock-unlock-port : id   : " id dnl)
  (let* ((port-des     `(id ,id))
         (port-tbl     (pc-port-tbl pc))
         (port-id      (get-designator-id port-des))
         (port-def     (port-tbl 'retrieve port-id))
         (port-type    (get-port-def-type port-def))
         (m3-pname     (m3-format-designator pc port-des))
         (port-typenam (m3-convert-port-type-scalar port-type))
         (adims        (array-dims port-type))
         )
    (set! *pd* port-def)

    (m3-initialize-array
     (lambda(txt) (sa port-typenam "." whch "(" txt " , cl)"))
     m3-pname
     adims
     'lock
     )
    )
  )

(define (m3-compile-waitfor pc stmt)
  (let* (
         (port-tbl     (pc-port-tbl pc))
         (ports        (cdr stmt))
         )

    ;;
    ;; the idea here is this..
    ;;
    ;; the waitfor is in a block of its own (it must be)
    ;; --a single process can't wait on a single channel twice concurrently
    ;;
    ;; entering the waitfor, we must have locked the ports of interest.
    ;;
    ;; if we don't need to wait, we unlock and proceed
    ;;
    ;; if we do need to wait, we ... remain locked and wait (atomically)
    ;; when we are awoken from wait, it is this same block, so we unwait
    ;; at the start (OK to unwait without waiting first)
    ;;
    ;; when we depart the waitfor, the ports must be unlocked and unwaited
    ;;
    ;; the wait is only active within this block, so that we don't wake
    ;; up the wrong code block.
    ;;
    ;; Note that: when we enter the block from elsewhere, we are not waiting.
    ;; But when we RETURN FALSE, we wait, so the next time we run, we enter
    ;; already waiting.  Unwait therefore has to be idempotent.
    ;; 
    
    (let loop ((p ports)
               (res (sa "VAR ready := 0; BEGIN " dnl)))
    
        (if (null? p)
            (sa
             (m3-compile-unwait pc `(XXX ,@ports)) ";" dnl
             res
             "IF ready = 0 THEN" dnl
             ;;(m3-compile-unlock pc `(XXX ,@ports)) ";" dnl
             (m3-compile-wait pc `(XXX ,@ports)) ";" dnl
             "  RETURN FALSE" dnl
             "ELSE" dnl
             (m3-compile-unlock pc `(XXX ,@ports)) dnl
             "END" dnl
             "END" dnl)
            (let* ((port-des `(id ,(car p)))
                   (port-id      (get-designator-id port-des))
                   (port-def     (port-tbl 'retrieve port-id))
                   (port-type    (get-port-def-type port-def))
                   (m3-pname     (m3-format-designator pc port-des))
                   (port-typenam (m3-convert-port-type-scalar port-type)))
              (loop (cdr p)
                    (sa res
                        (m3-compile-ready-port pc port-id) ";" dnl
                        )
                    )
              )
            )
        )
    )
  )

(define (m3-compile-ready-port pc id)
  (dis "m3-compile-ready-port : id   : " id dnl)
  (let* ((port-des     `(id ,id))
         (port-tbl     (pc-port-tbl pc))
         (port-id      (get-designator-id port-des))
         (port-def     (port-tbl 'retrieve port-id))
         (port-type    (get-port-def-type port-def))
         (m3-pname     (m3-format-designator pc port-des))
         (port-typenam (m3-convert-port-type-scalar port-type))
         (adims        (array-dims port-type))
         )
    (set! *pd* port-def)

    (m3-initialize-array
     (lambda(txt)
       (sa "IF " port-typenam ".Ready(" txt " , cl) THEN INC(ready) END" dnl)
       )
     m3-pname
     adims
     'lock
     )
    )
  )

(define m3-compile-lock   (curry m3-compile-lock-unlock "Lock"))

(define m3-compile-unlock (curry m3-compile-lock-unlock "Unlock"))

(define m3-compile-wait   (curry m3-compile-lock-unlock "Wait"))

(define m3-compile-unwait (curry m3-compile-lock-unlock "Unwait"))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
  
(define (m3-compile-local-if pc stmt)

  (dis  dnl
        "m3-compile-local-if : " stmt dnl
        dnl)

  (define wx (Wx.New))

  (define (w . x) (Wx.PutText wx (apply string-append x)))
  
  (w "IF FALSE THEN" dnl)
  (let loop ((p (cdr stmt)))

    (define (command)
      (m3-compile-write-stmt (indent-writer w "  ") pc (cadar p)))

    (cond ((null? p)
           ;; CHP-3: selection with no else — abort if no guard matched.
           ;; Per LRM: "no guard true" in a selection is a fatal error
           ;; when all guards depend only on local state.
           (if (chp3-mode?)
               (w "ELSE Debug.Error(\"selection: no matching guard\")" dnl))
           (w "END") (Wx.ToText wx)
           )

          ((eq? (caar p) 'else)
           (w "ELSE" dnl)
           (command)
           ;; else is always last — emit END directly, skip
           ;; procedure-mode halt (we have an explicit else).
           (w "END") (Wx.ToText wx)
           )
          
          (else
           ;; Guard values: in CHP-3 mode, guards may be either:
           ;; - Designators (boolean vars from implement-local-if)
           ;; - Comparison expressions (from abstract/decode chains)
           ;; Both compile to M3 BOOLEAN directly via m3-compile-value.
           (let ((guard-val (m3-compile-value pc 'x (caar p))))
             (w "ELSIF " guard-val " THEN" dnl))
           (command)
           (loop (cdr p))
           )
          );;dnoc
        );;tel
    )

(define (m3-compile-while pc stmt)
  (dis  dnl
        "m3-compile-while : " stmt dnl
        dnl)
  (define wx (Wx.New))

  (define (w . x) (Wx.PutText wx (apply string-append x)))

  (let ((cond-val (m3-compile-value pc 'x (cadr stmt))))
    (w "WHILE " cond-val " DO" dnl))
  (m3-compile-write-stmt (indent-writer w "  ") pc (caddr stmt))
  (w dnl
     "END(*WHILE*)")
     
  (Wx.ToText wx)
  )

               
(define (convert-sequential-loop-to-while seqloop)
  ;; unused for now (we can't call it from code generation---that's too late
  (let* ((dummy (get-loop-dummy seqloop))
         (range (get-loop-range seqloop))
         (stmt  (get-loop-stmt  seqloop)))
    `(sequence
       (assign (id ,dummy) ,(cadr range))
       (while (<= (id ,dummy) ,(caddr range))
              (sequence
                ,stmt
                (assign (id ,dummy) (+ ,*big1* (id ,dummy)))
                )
              )
       )
    )
  )

(define *known-stmt-types*
  '(recv send assign eval goto local-if while sequence sequential-loop skip
         structdecl lock unlock waitfor var1 proc-call)
  )

(define (m3-space-comments txt)
  (CitTextUtils.Replace
   (CitTextUtils.Replace txt "(*" "( *")
   "*)" "* )"))

(define (m3-compile-write-stmt w pc stmt)
  (let (
        (stmt-type (get-stmt-type stmt))
        (iw        (indent-writer w "      "))
        )

    (dis "m3-compile-write-stmt : stmt : " (stringify stmt) dnl)
    
    (if (member stmt-type *known-stmt-types*)
        (iw ((eval (symbol-append 'm3-compile- stmt-type)) pc stmt) ";(*m3cws*)" dnl)
        (error "Unknown statement type in : " stmt)
        )          
  
    (iw "(* " (m3-space-comments (stringify stmt)) " *)" dnl dnl)
    )
  )

;; var1 declarations inside blocks: in procedure mode, these are
;; pipeline-generated temporaries.  The VAR section already declares
;; all variables, so we just emit nothing.
(define (m3-compile-var1 pc stmt)
  "BEGIN (*var1*) END")

(define (m3-compile-structdecl pc stmt)
  "BEGIN END" ;; nothing for now
  )

(define (number->symbol x) (string->symbol (number->string x)))

(define (distinguish-labels label-lst)
  ;; here label-lst is a list of strings (not symbols)
  (let ((mls (multi label-lst)))
    (if (null? mls)
        label-lst
        (let loop ((p label-lst)
                   (res '())
                   (i 0))
          (cond ((null? p) (distinguish-labels (reverse res)))
                ((equal? (car mls) (car p))
                 (loop (cdr p)
                       (cons (sa (car p) "_" (number->string i))
                             res)
                       (+ i 1)))
                (else (loop (cdr p)
                            (cons (car p) res)
                            i))))
        );; fi
    )
  )

(define (m3-write-block w pc blk m3-label)

  ;; use the write procedure w
  ;; the process context pc
  ;; write the block blk
  ;; which is labelled m3-label, in Modula-3 code (a string)
  
  (dis (get-block-label blk) dnl)
  (dis "m3-write-block : blk : " (stringify blk) dnl)
  (dis "m3-write-block : lab : " (stringify m3-label) dnl)
  (let* ((lab         (cadr (get-block-label blk)))
         (btag        m3-label)
         (bnam        (string-append "Block_" btag))
         (tnam        (string-append "Text_" btag))
         (the-code    (cddr (filter-out-var1s blk)))

         (symtab      (pc-symtab pc))
         (the-scopes  (pc-scopes pc))
         (refvar-ids  (find-referenced-vars blk))
         (the-locals  (filter
                       (lambda(id)(eq? 'block (the-scopes 'retrieve id)))
                       refvar-ids))
         (structs

          ;; I think we have removed the structs from the blocks

          (filter  
                   (compose (yrruc member the-locals)
                            get-var1-id)
                   (filter (compose struct-type? (compose array-base-type
                                                          get-var1-type))
                             *the-decls*)))
         (v1s         (map make-var1-decl
                           the-locals
                           (map (curry symtab 'retrieve) the-locals)))
         );;*tel

    (dis "m3-write-block : the-locals : " the-locals dnl)
    (dis "m3-write-block : structs    : " structs dnl)

    (w
     "VAR " tnam " := Text.FromChars(" (MakeConstant.CharsFromText (stringify blk)) ");" dnl
     )
    (w "(* " dnl
       (m3-space-comments (ss blk))
       dnl
       " *)" dnl
       dnl)

    (w
     "PROCEDURE "bnam"(cl : Closure) : BOOLEAN =" dnl
     "  VAR" dnl)

    (map (lambda(dt) (w "    " dt dnl)) (map m3-convert-vardecl (filter identity v1s)))

    (w
     "  BEGIN" dnl
     "    WITH frame = cl.frame DO" dnl
     "      IF CspDebug.DebugSchedule THEN" dnl
     "         Debug.Out(Fmt.F(\"start %s:"lab"\" , frame.name))" dnl
     "      END;" dnl
     )
    ;; init local structs
    (map w (map m3-format-struct-init
                (map get-var1-id structs)
                (map get-var1-type structs)))
                  
    ;; the block text goes here
    (map (curry m3-compile-write-stmt w pc) the-code)

    (w 
     "    END(*WITH*);" dnl
     "    <*NOWARN*>RETURN TRUE(*handle fall-thru*)" dnl
     "  END " bnam ";(*m3wb*)" dnl
     dnl)
    )
  )

(define (m3-write-blocks w the-blocks pc)
  (let* ((wr-blks      (cdr the-blocks)) ;; skip the entry point
         (labs         (map cadr (map get-block-label wr-blks)))
         (m3-labs      (map m3-ident labs))
         (dist-m3-labs (distinguish-labels m3-labs))
         )
  (map (curry m3-write-block w pc) wr-blks dist-m3-labs)
  )
  )


(define (m3-make-intf mkfile-write intf)
  (dis "m3-make-intf : " intf dnl)
  (let ((intf-kind  (car intf))
        (intf-width (cdr intf)))
    (cond ((member intf-kind '(UInt SInt))
           (m3-write-int-intfs mkfile-write intf-kind intf-width))

          ;; CHP-3: RecordChan — emit quake entries for Type module
          ;; and Channel instantiation.  The .i3/.m3 files are already
          ;; generated by do-m3! during the -c phase.
          ((eq? intf-kind 'RecordChan)
           (let* ((rec-name intf-width)
                  (ns (m3-safe-name (if (symbol? rec-name)
                                       (symbol->string rec-name) rec-name)))
                  (type-mod (string-append "struct_" ns "_Type"))
                  (chan-mod (string-append "struct_" ns "_Chan")))
             (mkfile-write
              "derived_interface(\"" type-mod "\", HIDDEN)" dnl
              "derived_implementation(\"" type-mod "\")" dnl
              "build_generic_intf(\"" chan-mod "\", \"Channel\", [\""
              type-mod "\"], VISIBLE)" dnl
              "build_generic_impl(\"" chan-mod "\", \"Channel\", [\""
              type-mod "\", \"CspDebug\"])" dnl)))

          ;; CHP-3: BoolChan generic instantiation
          ((eq? intf-kind 'BoolChan)
           (mkfile-write
            "build_generic_intf(\"BoolChan\", \"Channel\", [\"BoolType\"], VISIBLE)" dnl
            "build_generic_impl(\"BoolChan\", \"Channel\", [\"BoolType\", \"CspDebug\"])" dnl))

          ;; CHP-3: DynamicIntChan — Channel(DynamicInt) for unbounded integers.
          ;; DynamicInt is shipped from cspsimlib; just instantiate the generic.
          ;; NOTE: also overridden at runtime in cast3c-topology.scm (§9b)
          ;; since this file is scompiled into cspclib.
          ((eq? intf-kind 'DynamicIntChan)
           (mkfile-write
            "build_generic_intf(\"DynamicIntChan\", \"Channel\", [\"DynamicInt\"], VISIBLE)" dnl
            "build_generic_impl(\"DynamicIntChan\", \"Channel\", [\"DynamicInt\", \"CspDebug\"])" dnl))

          ;; DynamicInt itself is already shipped — no generation needed.
          ((eq? intf-kind 'DynamicInt) 'skip)

          (else 'skip)
          )
    )
  )

(define *build-dir* "build/src/")
(define (build-dir) *build-dir*)

(define (m3-write-int-intfs mkfile-write intf-kind intf-width)
  (let* ((inm    (sa (symbol->string intf-kind) (number->string intf-width)))
         (intf   (cons intf-kind intf-width))
         (iwr    (FileWr.Open (sa (build-dir) inm ".i3")))
         (mwr    (FileWr.Open (sa (build-dir) inm ".m3")))
         (type   (int-intf->type intf))
         (native (m3-natively-representable-type? type))
         )
    
    (define (iw . x) (Wr.PutText iwr (apply string-append x)))
    (define (mw . x) (Wr.PutText mwr (apply string-append x)))

    ;; Generate Ops instantiation files directly so they can be
    ;; registered with derived_interface/derived_implementation
    ;; (build_generic_intf has build-ordering issues on clean builds)
    (let* ((ops-kind (if native "NarrowIntOps" "WideIntOps"))
           (ops-name (sa inm "Ops"))
           (ops-i3 (FileWr.Open (sa (build-dir) ops-name ".i3")))
           (ops-m3 (FileWr.Open (sa (build-dir) ops-name ".m3"))))
      (Wr.PutText ops-i3
        (sa "INTERFACE  " ops-name " = " ops-kind " (" inm ") END " ops-name "." dnl))
      (Wr.PutText ops-m3
        (sa "MODULE  " ops-name " = " ops-kind " (" inm ") END " ops-name "." dnl))
      (Wr.Close ops-i3)
      (Wr.Close ops-m3))

    (mkfile-write "Module      (\"" inm "\")" dnl
                  "SchemeStubs (\"" inm "\")" dnl
                  "Channel     (\"" inm "\" , \"" inm "\")" dnl
                  "Node        (\"" inm "\" , \"" inm "\")" dnl
                  "SchemeStubs (\"" inm "Chan\")" dnl
                  "derived_interface(\"" inm "Ops\", HIDDEN)" dnl
                  "derived_implementation(\"" inm "Ops\")" dnl
                  "SchemeStubs (\"" inm "Ops\")" dnl

                  )
    
    (iw "INTERFACE " inm ";" dnl
        "IMPORT Mpz;" dnl
        "IMPORT NativeInt, DynamicInt;" dnl
        "<*NOWARN*>IMPORT Word;" dnl
       dnl)

    (iw "CONST Width    = " intf-width ";" dnl)
    (iw "CONST Signed   = " (Fmt.Bool (eq? intf-kind 'SInt)) ";" dnl)
    (iw "VAR(*CONST*)   Min, Max : Mpz.T;" dnl)
    
    (if native
        (let* ((range  (m3-get-intf-range intf))
               (lo-txt (m3-format-literal (car range)  16))
               (hi-txt (m3-format-literal (cadr range) 16))
               ) 
          (iw
           (cond ;; special cases per open issue in CM3
            ((and (eq? intf-kind 'SInt)
                  (= intf-width 64))
             (sa "TYPE T = INTEGER;" dnl))

            ((and (eq? intf-kind 'UInt)
                  (= intf-width 63))
             (sa "TYPE T = CARDINAL;" dnl))
                 
            (else (sa "TYPE T = [ " lo-txt " .. " hi-txt " ];" dnl))
            )
           dnl
           "CONST Wide     = FALSE;" dnl
           dnl
           )
           (iw "CONST Mask     = Word.Minus(Word.Shift(1, Width), 1);" dnl)
           (iw "CONST NotMask  = Word.Not(Mask);" dnl)
        )

        (iw
         dnl
         "TYPE T = DynamicInt.T;" dnl
         dnl
         "CONST Wide     = TRUE;" dnl
         dnl
         "VAR(*CONST*) Mask, NotMask : Mpz.T;" dnl
         dnl
        )
        )

    (iw "CONST Brand = \"" inm "\";" dnl
        dnl
        "PROCEDURE ForceRange(VAR tgt : T;  src : T);" dnl
        "PROCEDURE Copy(VAR dst : T; READONLY src : T);" dnl
        "PROCEDURE Init(VAR x : T);" dnl
        dnl
        )

    (iw dnl
        "END " inm "." dnl)
    (mw "MODULE " inm ";" dnl
        dnl
        "IMPORT Mpz;" dnl
        "IMPORT Word;" dnl
        "IMPORT CspDebug, Debug;" dnl
        "IMPORT NativeInt, DynamicInt;" dnl
        dnl)

    (if native
        (mw "PROCEDURE ForceRange(VAR tgt : T; src : T) =" dnl
            "  BEGIN tgt := Word.And(src, Mask) END ForceRange;" dnl
            dnl
            )
        
        (mw "PROCEDURE ForceRange(VAR tgt : T; src : T) =" dnl
            "  BEGIN" dnl
            "    Mpz.and(tgt, src, Mask);" dnl
            (if (eq? 'SInt intf-kind)
                (sa
                 "    IF Mpz.tstbit(tgt, Width - 1) = 1 THEN" dnl
                 "      Mpz.com(tgt, tgt);" dnl
                 "      Mpz.and(tgt, tgt, Mask);" dnl
                 "      Mpz.sub(tgt, tgt, One)" dnl
                 "    END" dnl)
                ""
                )
            "  END ForceRange;" dnl
            dnl)
        )

    ;; Copy and Init for the Channel generic's Type parameter
    (mw "PROCEDURE Copy(VAR dst : T; READONLY src : T) =" dnl
        "  BEGIN dst := src END Copy;" dnl
        "PROCEDURE Init(<*UNUSED*>VAR x : T) =" dnl
        "  BEGIN END Init;" dnl
        dnl)

    (mw dnl
        (if native "VAR One : INTEGER;" "VAR One : T;") dnl
        "BEGIN" dnl
        )
    
        (let* ((range  (m3-get-intf-range intf))
               (lo-txt (m3-format-literal (car range)  16))
               (hi-txt (m3-format-literal (cadr range) 16))
               ) 
          (if native
              (begin
                (mw "  Min := Mpz.New();" dnl)
                (mw "  Max := Mpz.New();" dnl)
                (mw "  Mpz.init_set_si(Min, " lo-txt ");" dnl)
                (mw "  Mpz.init_set_si(Max, " hi-txt ");" dnl)
                (mw "  One := 1;" dnl)
                )
              (begin
                (mw "  Min := Mpz.New();" dnl)
                (mw "  Max := Mpz.New();" dnl)
                (mw "  EVAL Mpz.init_set_str(Min, \"" lo-txt "\", 16);" dnl)
                (mw "  EVAL Mpz.init_set_str(Max, \"" hi-txt "\", 16);" dnl)
                (mw "  Mask := Mpz.New();" dnl)
                (mw "  NotMask := Mpz.New();" dnl)
                (mw "  Mpz.set_ui   (Mask, 1);" dnl)
                (mw "  Mpz.LeftShift(Mask, Mask, Width);" dnl)
                (mw "  Mpz.sub_ui   (Mask, Mask, 1);" dnl)
                (mw "  Mpz.com      (NotMask, Mask);" dnl)
                (mw "  One := Mpz.NewInt(1);" dnl
                    dnl)
                        
              )
          )
        )
    (mw "END " inm "." dnl)
    (Wr.Close iwr)
    (Wr.Close mwr)
    )
  )

;; ===================================================================
;; m3-gen-type-module — recursive Type module generation (CHP-3)
;; ===================================================================
;;
;; Single recursive function that generates a Type module (.i3/.m3)
;; for ANY CHP-3 type.  Dispatches on the type expression form:
;;
;;   Scalar (bool, bounded int, unbounded, enum, set):
;;     return pre-existing module name, no generation.
;;   Record: recurse on each field, generate struct_Name_Type module.
;;   Array:  recurse on element type, generate array_Lo_Hi_Elem_Type.
;;   Named:  expand alias and recurse.
;;
;; Each generated module satisfies the Channel generic contract:
;;   TYPE T; CONST Width, Brand; PROCEDURE Copy, Init.
;;
;; Caching: *generated-type-modules* maps type-key → module-name.

(define *generated-type-modules* '())

;; Capitalize first character.  "pair" -> "Pair".
(define (m3-capitalize-first s)
  (if (or (= (string-length s) 0)
          (not (char>=? (string-ref s 0) #\a))
          (not (char<=? (string-ref s 0) #\z)))
      s
      (string-append
       (string (integer->char (- (char->integer (string-ref s 0)) 32)))
       (substring s 1 (string-length s)))))

;; Normalize a name for use in M3 module names.
;; Removes dots, underscores become double underscores.
(define (m3-safe-name s)
  (let ((s (if (symbol? s) (symbol->string s) s)))
    (let loop ((i 0) (acc ""))
      (if (= i (string-length s)) acc
          (let ((c (string-ref s i)))
            (cond ((char=? c #\.) (loop (+ i 1) (string-append acc "_")))
                  (else (loop (+ i 1) (string-append acc (string c))))))))))


;; Is this an unbounded integer type (DynamicInt)?
(define (m3-unbounded-int? ty)
  (and (pair? ty) (eq? (car ty) 'integer)
       (let ((w (cadddr ty)))
         (or (null? w)
             (and (not (number? w)) (not (bigint? w)))))))

;; Main entry point.
;; type-expr: cspc-format type expression
;; dir:       output directory (string, with trailing /)
;; Returns:   M3 module name (string)
(define (m3-gen-type-module type-expr dir)
  ;; Check cache
  (let ((cached (assoc (stringify type-expr) *generated-type-modules*)))
    (if cached (cdr cached)
        (m3-gen-type-module-uncached type-expr dir))))

;; Extract bit width directly from a cspc-format type expression.
;; Returns an integer width, or #f if the type has no fixed width.
(define (cspc-type-width ty)
  (cond ((not (pair? ty)) #f)
        ((and (pair? ty) (eq? (car ty) 'integer))
         (let ((w (cadddr ty)))
           (if (or (number? w) (bigint? w)) w #f)))
        ((and (pair? ty) (eq? (car ty) 'boolean)) 1)
        ((and (pair? ty) (eq? (car ty) 'structure)) #f)
        ((and (pair? ty) (eq? (car ty) 'array))
         (let* ((bounds (cadr ty))
                (lo (cadr bounds))
                (hi (caddr bounds))
                (elem-w (cspc-type-width (caddr ty))))
           (if (and (number? lo) (number? hi) (number? elem-w))
               (* elem-w (+ 1 (- hi lo)))
               #f)))
        (else #f)))

;; Convert a *the-struct-tbl* entry to *cast3c-record-types* layout format.
;; Input:  (structdecl name (decl1 (id fname) cspc-type none ()) ...)
;; Output: (name . ((fname offset width cspc-type) ...))
(define (struct-tbl-entry-to-registry sname sd)
  (let* ((fields (cddr sd))  ;; skip 'structdecl and name
         (offset 0))
    (cons sname
          (map (lambda (f)
                 (let* ((fname (cadr (cadr f)))  ;; (id fname) → fname
                        (ftype (caddr f))
                        (fw (or (cspc-type-width ftype) 0))
                        (result (list fname offset fw ftype)))
                   (set! offset (+ offset fw))
                   result))
               fields))))

(define (m3-gen-type-module-uncached type-expr dir)
  (cond
    ;; --- Boolean ---
    ((and (pair? type-expr) (eq? (car type-expr) 'boolean))
     "BoolType")

    ;; --- Bounded integer (natively representable) ---
    ((and (pair? type-expr) (eq? (car type-expr) 'integer)
          (not (m3-unbounded-int? type-expr)))
     (let* ((signed (eq? (caddr type-expr) #t))
            (width  (cadddr type-expr))
            (w      (if (bigint? width) (bf width) (number->string width))))
       (if signed (string-append "SInt" w)
           (string-append "UInt" w))))

    ;; --- Unbounded integer — DynamicInt (Mpz.T) at runtime ---
    ((and (pair? type-expr) (eq? (car type-expr) 'integer)
          (m3-unbounded-int? type-expr))
     "DynamicInt")

    ;; --- Nil type ---
    ((and (pair? type-expr) (eq? (car type-expr) 'nil-type))
     "BoolType")  ;; Width=0 channel uses BoolType with Width overridden

    ;; --- Structure (cspc format) ---
    ((and (pair? type-expr) (eq? (car type-expr) 'structure))
     (let* ((sname (caddr type-expr))
            (sname-sym (if (string? sname) (string->symbol sname) sname))
            (sd (*the-struct-tbl* 'retrieve sname-sym)))
       (if (eq? sd '*hash-table-search-failed*)
           (error "m3-gen-type-module: unresolved structure" type-expr)
           (m3-gen-record-from-registry sname
             (struct-tbl-entry-to-registry sname-sym sd) dir))))

    ;; --- Record type (raw elaborator format, fields already cspc) ---
    ((and (pair? type-expr) (eq? (car type-expr) 'record-type))
     (m3-gen-record-type-module type-expr 'anon dir))

    ;; --- String type (TEXT in Modula-3) ---
    ((and (pair? type-expr) (eq? (car type-expr) 'string))
     "StringType")

    ;; --- Array type ---
    ((or (and (pair? type-expr) (eq? (car type-expr) 'array))
         (and (pair? type-expr) (eq? (car type-expr) 'array-type)))
     (m3-gen-array-type-module type-expr dir))

    (else
     (error "m3-gen-type-module: unhandled type expression: "
            type-expr))))


;; ---------------------------------------------------------------
;; Record type module generation
;; ---------------------------------------------------------------

;; Generate a Type module from a record-type S-expression.
;; type-expr: (record-type (field "name1" type1) (field "name2" type2) ...)
;; rec-name:  symbol or string, the record name (for module naming)
;; dir:       output directory
(define (m3-gen-record-type-module type-expr rec-name dir)
  (let* ((name-str (cond ((symbol? rec-name) (symbol->string rec-name))
                         ((string? rec-name) rec-name)
                         (else "anon")))
         (mod-name (string-append "struct_" (m3-safe-name name-str) "_Type"))
         (fields   (filter (lambda (f)
                             (and (pair? f) (eq? (car f) 'field)))
                           (cdr type-expr)))
         ;; Recurse on each field type to get its Type module name
         (field-info
          (map (lambda (f)
                 (let* ((fname-raw (cadr f))
                        (fname (m3-ident (if (string? fname-raw)
                                            (string->symbol fname-raw)
                                            fname-raw)))
                        (ftype (caddr f))  ;; already cspc format (lowered by cast3c-records)
                        (fmod  (m3-gen-type-module ftype dir))
                        (fwidth (or (cspc-type-width ftype) 0)))
                   (list fname fmod fwidth)))
               fields))
         (total-width (apply + (map caddr field-info)))
         (type-key (stringify type-expr)))

    ;; Check cache (may have been generated by a recursive call)
    (let ((cached (assoc type-key *generated-type-modules*)))
      (if cached (cdr cached)
          (begin
            ;; Cache before writing (in case of mutual references)
            (set! *generated-type-modules*
                  (cons (cons type-key mod-name)
                        *generated-type-modules*))
            ;; Also cache under (structure #f name) key — this is
            ;; the format that m3-type, m3-compile-assign, and the
            ;; struct-skip logic use to look up generated modules.
            (if (not (eq? rec-name 'anon))
                (set! *generated-type-modules*
                      (cons (cons (string-append "(structure #f "
                                    (if (symbol? rec-name)
                                        (symbol->string rec-name)
                                        (if (string? rec-name) rec-name "?"))
                                    ")")
                                  mod-name)
                            *generated-type-modules*)))

            ;; Collect unique imports
            (let ((imports (let loop ((fi field-info) (acc '()))
                             (if (null? fi) (reverse acc)
                                 (let ((fmod (cadr (car fi))))
                                   (if (member fmod acc)
                                       (loop (cdr fi) acc)
                                       (loop (cdr fi) (cons fmod acc))))))))

              ;; Write .i3
              (let ((iwr (FileWr.Open (sa dir mod-name ".i3"))))
                (define (iw . x) (Wr.PutText iwr (apply string-append x)))
                (iw "(* Generated by cast3c — record type module *)" dnl)
                (iw "INTERFACE " mod-name ";" dnl)
                (for-each (lambda (imp) (iw "IMPORT " imp ";" dnl))
                          imports)
                (iw dnl)
                (iw "TYPE T = RECORD" dnl)
                (for-each
                 (lambda (fi)
                   (iw "  " (car fi) " : " (cadr fi) ".T;" dnl))
                 field-info)
                (iw "END;" dnl dnl)
                (iw "CONST Width = " (number->string total-width) ";" dnl)
                (iw "CONST Brand = \"" name-str "\";" dnl dnl)
                (iw "PROCEDURE Copy(VAR dst : T; READONLY src : T);" dnl)
                (iw "PROCEDURE Init(VAR x : T);" dnl dnl)
                (iw "END " mod-name "." dnl)
                (Wr.Close iwr))

              ;; Write .m3
              (let ((mwr (FileWr.Open (sa dir mod-name ".m3"))))
                (define (mw . x) (Wr.PutText mwr (apply string-append x)))
                (mw "(* Generated by cast3c — record type module *)" dnl)
                (mw "MODULE " mod-name ";" dnl)
                (for-each (lambda (imp) (mw "IMPORT " imp ";" dnl))
                          imports)
                (mw dnl)

                ;; Copy: call FieldType.Copy for every field
                (mw "PROCEDURE Copy(VAR dst : T; READONLY src : T) =" dnl)
                (mw "  BEGIN" dnl)
                (for-each
                 (lambda (fi)
                   (mw "    " (cadr fi) ".Copy(dst." (car fi)
                       ", src." (car fi) ");" dnl))
                 field-info)
                (mw "  END Copy;" dnl dnl)

                ;; Init: call FieldType.Init for every field
                (mw "PROCEDURE Init(VAR x : T) =" dnl)
                (mw "  BEGIN" dnl)
                (for-each
                 (lambda (fi)
                   (mw "    " (cadr fi) ".Init(x." (car fi) ");" dnl))
                 field-info)
                (mw "  END Init;" dnl dnl)
                (mw "BEGIN END " mod-name "." dnl)
                (Wr.Close mwr))

              (display (string-append "m3-gen-type-module: generated "
                                      mod-name " (" (number->string (length fields))
                                      " fields, " (number->string total-width) " bits)"))
              (newline)
              mod-name))))))

;; Generate record Type module from the *cast3c-record-types* registry.
;; Registry entries: (name . ((field-name offset width cspc-type) ...))
(define (m3-gen-record-from-registry rec-name entry dir)
  (let* ((name-str (if (symbol? rec-name) (symbol->string rec-name) rec-name))
         (mod-name (string-append "struct_" (m3-safe-name name-str) "_Type"))
         (layout (cdr entry))
         ;; Recurse on each field's cspc-type
         (field-info
          (map (lambda (f)
                 (let* ((fname-raw (car f))
                        (fname (m3-ident (if (string? fname-raw)
                                            (string->symbol fname-raw)
                                            fname-raw)))
                        (fwidth (caddr f))
                        (cspc-type (cadddr f))
                        (fmod (m3-gen-type-module cspc-type dir)))
                   (list fname fmod fwidth)))
               layout))
         (total-width (apply + (map caddr field-info)))
         (type-key (string-append "structure:" name-str)))

    ;; Check cache
    (let ((cached (assoc type-key *generated-type-modules*)))
      (if cached (cdr cached)
          (begin
            (set! *generated-type-modules*
                  (cons (cons type-key mod-name) *generated-type-modules*))
            ;; Also cache under (structure #f name) key for m3-type lookup
            (set! *generated-type-modules*
                  (cons (cons (string-append "(structure #f " name-str ")")
                              mod-name)
                        *generated-type-modules*))

            (let ((imports (let loop ((fi field-info) (acc '()))
                             (if (null? fi) (reverse acc)
                                 (let ((fmod (cadr (car fi))))
                                   (if (member fmod acc)
                                       (loop (cdr fi) acc)
                                       (loop (cdr fi) (cons fmod acc))))))))

              ;; Write .i3
              (let ((iwr (FileWr.Open (sa dir mod-name ".i3"))))
                (define (iw . x) (Wr.PutText iwr (apply string-append x)))
                (iw "(* Generated by cast3c — record type module *)" dnl)
                (iw "INTERFACE " mod-name ";" dnl)
                (for-each (lambda (imp) (iw "IMPORT " imp ";" dnl)) imports)
                (iw dnl)
                (iw "TYPE T = RECORD" dnl)
                (for-each
                 (lambda (fi) (iw "  " (car fi) " : " (cadr fi) ".T;" dnl))
                 field-info)
                (iw "END;" dnl dnl)
                (iw "CONST Width = " (number->string total-width) ";" dnl)
                (iw "CONST Brand = \"" name-str "\";" dnl dnl)
                (iw "PROCEDURE Copy(VAR dst : T; READONLY src : T);" dnl)
                (iw "PROCEDURE Init(VAR x : T);" dnl dnl)
                (iw "END " mod-name "." dnl)
                (Wr.Close iwr))

              ;; Write .m3
              (let ((mwr (FileWr.Open (sa dir mod-name ".m3"))))
                (define (mw . x) (Wr.PutText mwr (apply string-append x)))
                (mw "(* Generated by cast3c — record type module *)" dnl)
                (mw "MODULE " mod-name ";" dnl)
                (for-each (lambda (imp) (mw "IMPORT " imp ";" dnl)) imports)
                (mw dnl)
                (mw "PROCEDURE Copy(VAR dst : T; READONLY src : T) =" dnl)
                (mw "  BEGIN" dnl)
                (for-each
                 (lambda (fi)
                   (mw "    " (cadr fi) ".Copy(dst." (car fi)
                       ", src." (car fi) ");" dnl))
                 field-info)
                (mw "  END Copy;" dnl dnl)
                (mw "PROCEDURE Init(VAR x : T) =" dnl)
                (mw "  BEGIN" dnl)
                (for-each
                 (lambda (fi)
                   (mw "    " (cadr fi) ".Init(x." (car fi) ");" dnl))
                 field-info)
                (mw "  END Init;" dnl dnl)
                (mw "BEGIN END " mod-name "." dnl)
                (Wr.Close mwr))

              (display (string-append "m3-gen-type-module: generated "
                                      mod-name " (from registry, "
                                      (number->string (length layout)) " fields)"))
              (newline)
              mod-name))))))


;; ---------------------------------------------------------------
;; Array type module generation
;; ---------------------------------------------------------------

(define (m3-gen-array-type-module type-expr dir)
  (let* ((bounds (if (and (pair? type-expr) (eq? (car type-expr) 'array-type))
                     (array-type-bounds type-expr)
                     ;; cspc format: (array (range lo hi) elem)
                     (list (cadr (cadr type-expr))
                           (caddr (cadr type-expr))
                           (caddr type-expr))))
         (lo (car bounds))
         (hi (cadr bounds))
         (elem-type (caddr bounds))
         ;; Recurse on element type
         (elem-mod (m3-gen-type-module elem-type dir))
         (lo-str (number->string lo))
         (hi-str (number->string hi))
         (mod-name (string-append "array_" lo-str "_" hi-str "_"
                                  elem-mod "_Type"))
         (count (+ 1 (- hi lo)))
         (elem-width (cspc-type-width elem-type))
         (total-width (if (number? elem-width) (* count elem-width) -1))
         (type-key (stringify type-expr)))

    ;; Check cache
    (let ((cached (assoc type-key *generated-type-modules*)))
      (if cached (cdr cached)
          (begin
            (set! *generated-type-modules*
                  (cons (cons type-key mod-name) *generated-type-modules*))

            ;; Write .i3
            (let ((iwr (FileWr.Open (sa dir mod-name ".i3"))))
              (define (iw . x) (Wr.PutText iwr (apply string-append x)))
              (iw "(* Generated by cast3c — array type module *)" dnl)
              (iw "INTERFACE " mod-name ";" dnl)
              (iw "IMPORT " elem-mod ";" dnl dnl)
              (iw "TYPE T = ARRAY [" lo-str " .. " hi-str "] OF "
                  elem-mod ".T;" dnl dnl)
              (iw "CONST Width = " (number->string total-width) ";" dnl)
              (iw "CONST Brand = \"array_" lo-str "_" hi-str "_"
                  elem-mod "\";" dnl dnl)
              (iw "PROCEDURE Copy(VAR dst : T; READONLY src : T);" dnl)
              (iw "PROCEDURE Init(VAR x : T);" dnl dnl)
              (iw "END " mod-name "." dnl)
              (Wr.Close iwr))

            ;; Write .m3
            (let ((mwr (FileWr.Open (sa dir mod-name ".m3"))))
              (define (mw . x) (Wr.PutText mwr (apply string-append x)))
              (mw "(* Generated by cast3c — array type module *)" dnl)
              (mw "MODULE " mod-name ";" dnl)
              (mw "IMPORT " elem-mod ";" dnl dnl)
              (mw "PROCEDURE Copy(VAR dst : T; READONLY src : T) =" dnl)
              (mw "  BEGIN" dnl)
              (mw "    FOR i := " lo-str " TO " hi-str " DO" dnl)
              (mw "      " elem-mod ".Copy(dst[i], src[i])" dnl)
              (mw "    END" dnl)
              (mw "  END Copy;" dnl dnl)
              (mw "PROCEDURE Init(VAR x : T) =" dnl)
              (mw "  BEGIN" dnl)
              (mw "    FOR i := " lo-str " TO " hi-str " DO" dnl)
              (mw "      " elem-mod ".Init(x[i])" dnl)
              (mw "    END" dnl)
              (mw "  END Init;" dnl dnl)
              (mw "BEGIN END " mod-name "." dnl)
              (Wr.Close mwr))

            (display (string-append "m3-gen-type-module: generated "
                                    mod-name))
            (newline)
            mod-name)))))


(define (m3-get-intf-range intf)
  (get-type-range (int-intf->type intf))
  )

(define (int-intf? intf)
  (member (car intf) '(UInt SInt)))

(define (int-intf->type intf)
  (case (car intf)
    ((UInt) (make-integer-type #f (cdr intf)))
    ((SInt) (make-integer-type #t (cdr intf)))
    (else (error))))

(define (m3-make-scope-map the-blocks the-decls cell-info)
  ;; a bound identifier can have four types of scope:
  ;; 1. block local
  ;; 2. process local
  ;; 3. parallel-loop dummy
  ;; 4. a port reference

  (define tbl (make-hash-table 100 atom-hash))

  (define (make-add! tag) (lambda(id)(tbl 'add-entry! id tag)))

  (map (make-add! 'block)
       (apply append (map get-loop-dummies the-blocks)))
  
  (map (make-add! 'port)
       (map get-port-id (get-ports cell-info)))

  (map (make-add! 'process)
       (m3-frame-variables the-blocks the-decls cell-info))

  (map (make-add! 'parallel-dummy)
       (apply append (map find-parallel-loop-dummies the-blocks)))

  (let* ((all-refs     (apply append (map find-referenced-vars the-blocks)))
         (block-locals (set-diff all-refs (tbl 'keys))))
    (map (make-add! 'block) block-locals)
    )

  tbl
  )

(define (find-parallel-loop-dummies prog)
  (define res '())
  (define (visit s)
    (if (eq? 'parallel-loop (get-stmt-type s))
        (begin (set! res (cons (get-loop-dummy s) res)) s)
        s)
    )

  (visit-stmt prog visit identity identity)
  res
  )

;;(define (make-decls) (gen-decls text9 *proposed-types* ))

(define (truncate-file fn) (Wr.Close (FileWr.Open fn)))

(define (append-text fn . text)
  (let ((wr (FileWr.OpenAppend fn)))
    (map (lambda(txt)(display txt wr)) text)
    (Wr.Close wr)
    )
  'ok
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; The PROCESS CONTEXT pc contains five things:
;; car     : a symtab built from the-decls
;; cadr    : the cell-info
;; caddr   : the struct-tbl
;; cadddr  : scopes for each variable
;; caddddr : the port table
;;

(define (make-proc-context
         symtab cell-info struct-tbl scopes port-tbl constants arrays)
  (list          symtab cell-info struct-tbl scopes port-tbl constants arrays))

(define pc-symtab      car)
(define pc-cell-info   cadr)
(define pc-struct-tbl  caddr)
(define pc-scopes      cadddr)
(define pc-port-tbl    caddddr)
(define pc-constants   cadddddr)
(define pc-arrays      caddddddr)

(define (write-m3overrides!)
  (let ((wr (FileWr.Open (sa (build-dir) "m3overrides"))))
    (Wr.PutText wr (sa "include(\"" *m3utils*"/m3overrides\")" dnl))
    (Wr.Close wr)
    )
  )

(define *m3-standard-packages*
  '("libm3"
    "cit_util"
    "parseparams"
    "mscheme"
    "modula3scheme"
    "sstubgen"
    "cspsimlib"
    "cspgrammar"
    )
  )

(define *all-stubs*
  '(CspExpression CspExpressionPublic CspExpressionSeq
                  CspStatement CspStatementPublic CspStatementSeq CspType CspTypePublic CspStructMember CspStructMemberSeq CspAst CspGuardedCommand CspGuardedCommandSeq CspDeclaration CspDeclarationPublic CspDeclarationSeq CspDirection CspRange CspInterval CspDeclarator CspDeclaratorSeq CspStructDeclarator CspStructDeclaratorSeq CspSyntax CspPort CspPortSeq AtomCspPortSeqTbl TextCspPortSeqTbl FiniteInterval VaryBits DynamicInt WideInt NativeInt Debug Math Text TextWr FileWr Wr FileRd Rd TextRd SchemeEnvironment SchemeUtils Fmt Atom Word Env CitTextUtils FS FileFinder RegEx TextSeq Fingerprint Mpz
                  )
  )

(define *the-stubs*
  '(CspSyntax
    DynamicInt WideInt NativeInt
    Debug
    Math
    Text TextWr FileWr Wr FileRd Rd TextRd
    SchemeEnvironment
    Fmt Atom Word Env
    CitTextUtils
    FS
    RegEx TextSeq
    Fingerprint
    Mpz
    CspCompiledScheduler1
    CspChannelOps1
    TextPortTbl
    TextFrameTbl
    CspFrame
    CspCompiledProcess
    )
  )



(define (write-m3makefile-header!)
  (let ((wr (FileWr.Open (sa (build-dir) "m3makefile"))))

    (map (curry Wr.PutText wr)
         (map (lambda(intf)(sa "import(\"" intf "\")" dnl))
              *m3-standard-packages*))

    (define (w . x) (Wr.PutText wr (apply string-append x)))

    (w "m3_optimize(\"T\")" dnl)
    (w "interface(\"CspDebug\")" dnl)
    (w "build_generic_intf(\"CspChannelOps1\", \"CspChannelOps\", [], VISIBLE)" dnl)
    (w "build_generic_impl(\"CspChannelOps1\", \"CspChannelOps\", [\"CspDebug\"])" dnl)
    (w "build_generic_intf(\"CspCompiledScheduler1\", \"CspCompiledScheduler\", [], VISIBLE)" dnl)
    (w "build_generic_impl(\"CspCompiledScheduler1\", \"CspCompiledScheduler\", [\"CspDebug\"])" dnl)

    (w dnl)
    (Wr.PutChar wr dnl)
    
    (Wr.Close wr)
    )
  )

(define (write-m3makefile-footer!)
  (let ((wr (FileWr.OpenAppend (sa (build-dir) "m3makefile"))))
    (Wr.PutChar wr dnl)
    (map (lambda(sym)
           (Wr.PutText wr (sa "SchemeStubs(\"" (symbol->string sym) "\")" dnl)))
         *the-stubs*)
    (Wr.PutText wr (sa "ExportSchemeStubs (\"sim\")" dnl))
    (Wr.PutText wr (sa "importSchemeStubs ()" dnl))
    (Wr.PutText wr (sa "implementation (\"SimMain\")" dnl))
    (Wr.PutText wr (sa "program (\"sim\")" dnl))
    (Wr.Close wr)
    )
  )

(define (node->uint-intf intf)
  (cond ((eq? 'Node       (car intf)) (cons 'UInt (cdr intf)))
        ((eq? 'BoolChan   (car intf)) intf)  ;; CHP-3: pass through
        ((eq? 'RecordChan (car intf)) intf)  ;; CHP-3: pass through
        (else intf))
  )

(define (ops-intfs intfs)
  (filter identity
          (map
           (lambda(intf)
             (if (member (car intf) '(SInt UInt))
                 (cons (symbol-append (car intf) 'Ops) (cdr intf))
                 #f))
           intfs)
          )
  )

(define (find-structdecls blks)
  (apply append (map (curry find-stmts 'structdecl) blks)))

(define (base-type type)
  (if (array-type? type) (array-base-type type) type))

(define (m3-format-struct-init id stype)
  (let* ((snm   (struct-type-name (base-type stype)))
         (adims (array-dims stype))
         (m3id  (m3-ident id)))

    (let ((use-type-mod? (and (chp3-mode?)
                             (assoc (string-append "(structure #f "
                                      (if (symbol? snm) (symbol->string snm) "?") ")")
                                    *generated-type-modules*))))
      (if use-type-mod?
          ;; CHP-3: use the generated Type module's Init procedure
          (let ((type-mod (string-append "struct_"
                            (m3-safe-name (if (symbol? snm) (symbol->string snm) snm))
                            "_Type")))
            (sa "(*struct-init "m3id"*)" dnl
            (m3-initialize-array
             (lambda(txt)
               (sa "      " type-mod ".Init( " txt " );" dnl))
             (sa "frame." m3id)
             adims
             'struct_init)))
          ;; FCSP / non-channel: use the inline struct_pair_initialize procedure
          (let ((m3snm (m3-struct snm)))
            (sa "(*struct-init "m3id"*)" dnl
            (m3-initialize-array
             (lambda(txt)
               (sa "      " m3snm "_initialize( " txt " );" dnl))
             (sa "frame." m3id)
             adims
             'struct_init))))))
  )


(define *the-decls* #f)
(define *the-var-intfs* #f)

;; Accumulator for UInt/SInt imports discovered during CHP-3 procedure
;; code generation.  Procedure formals may reference types (e.g. UInt4.T)
;; that are not tracked by m3-map-declbuild (which requires bigint widths).
;; Entries are (UInt . N) or (SInt . N) pairs.  Cleared at the start of
;; cast3c-compile-all-procedures; merged into the .imports file by do-m3!.
(define *procedure-signature-imports* '())
;; Subset of *procedure-signature-imports* that appear in the .i3 file
;; (procedure formals and return types only, not internal variables).
(define *procedure-i3-imports* '())

;; Parse a M3 type string like "UInt4.T" → (UInt . 4), "SInt8.T" → (SInt . 8).
;; Returns #f for unrecognized patterns.
(define (m3-type-string-to-import s)
  ;; Extract UIntN or SIntN import from an M3 type string.
  ;; Handles both direct types (UInt8.T) and compound types
  ;; (ARRAY [0..3] OF UInt8.T) by searching for the pattern.
  (define (find-sized-type prefix)
    ;; Search for prefix followed by digits and ".T" in s.
    (let ((plen (Text.Length prefix))
          (slen (Text.Length s)))
      (let loop ((i 0))
        (if (> (+ i plen 3) slen) #f  ;; need at least prefix+digit+".T"
            (if (string=? (Text.Sub s i plen) prefix)
                ;; Found prefix — extract the number before ".T"
                (let num-loop ((j (+ i plen)) (digits ""))
                  (cond
                    ((>= j slen) #f)
                    ((char-numeric? (string-ref s j))
                     (num-loop (+ j 1) (string-append digits (string (string-ref s j)))))
                    ((and (> (Text.Length digits) 0)
                          (<= (+ j 1) slen)
                          (string=? (Text.Sub s j 2) ".T"))
                     (let ((n (string->number digits)))
                       (if n (cons (string->symbol prefix) n) #f)))
                    (else #f)))
                (loop (+ i 1)))))))
  (or (find-sized-type "UInt")
      (find-sized-type "SInt")))

(define (m3-write-debug-template di3wr)
  (define (intf . x) (Wr.PutText di3wr (apply string-append x)))

  (intf "INTERFACE CspDebug;" dnl
        "CONST DebugSelect   = FALSE;" dnl
        "CONST DebugRecv     = FALSE;" dnl
        "CONST DebugSend     = FALSE;" dnl
        "CONST DebugProbe    = FALSE;" dnl
        "CONST DebugSchedule = FALSE;" dnl
        "CONST DebugLock     = FALSE;" dnl
        "END CspDebug." dnl
        )
)

;; Procedure compilation mode flag.
;; When #t, scratch variables use bare names instead of frame.X.
(define *procedure-codegen-mode* #f)

;; Set to the procedure name (string) when compiling a procedure body.
;; Used by insert-block-labels to detect illegal blocking ops.
(define *compiling-procedure* #f)

;; Extract formal type from a formal node.
;; Returns the type S-expression or #f.
(define (m3-oa-formal-type f)
  (if (not f) #f
      (let ((rest (cddr f)))
        (cond ((null? rest) #f)
              ((and (symbol? (car rest))
                    (memq (car rest) '(- + +-)))
               (if (pair? (cdr rest)) (cadr rest) #f))
              (else (car rest))))))

;; Check if a formal type is open-array.
(define (m3-oa-formal? f)
  (let ((ty (m3-oa-formal-type f)))
    (and (pair? ty) (eq? (car ty) 'open-array))))

;; Compute the len arg for an open-array actual.
(define (m3-oa-len-arg m3-arg raw-arg)
  (if (and raw-arg (pair? raw-arg)
           (eq? (car raw-arg) 'id)
           (symbol? (cadr raw-arg))
           *open-array-formals*
           (memq (cadr raw-arg) *open-array-formals*))
      (m3-ident
       (string->symbol
        (string-append (symbol->string (cadr raw-arg)) "__len")))
      (sa "NUMBER(" m3-arg ")")))

;; Expand a proc-call arg list by appending NUMBER(actual) after each
;; arg whose corresponding formal is open-array typed.
(define (m3-expand-open-array-args pc proc-name-sym m3-args raw-args)
  (define (do-expand formals)
    (let loop ((ms m3-args) (rs raw-args) (fs formals) (acc '()))
      (if (null? ms)
          (reverse acc)
          (let ((f (if (pair? fs) (car fs) #f))
                (m3-arg (car ms))
                (raw-arg (if (pair? rs) (car rs) #f)))
            (if (m3-oa-formal? f)
                (loop (cdr ms)
                      (if (pair? rs) (cdr rs) '())
                      (if (pair? fs) (cdr fs) '())
                      (cons (m3-oa-len-arg m3-arg raw-arg)
                            (cons m3-arg acc)))
                (loop (cdr ms)
                      (if (pair? rs) (cdr rs) '())
                      (if (pair? fs) (cdr fs) '())
                      (cons m3-arg acc)))))))
  (if (not (and (chp3-mode?) *the-proc-tbl*))
      m3-args
      (let ((entry (*the-proc-tbl* 'retrieve proc-name-sym)))
        (if (or (not (pair? entry))
                (eq? entry '*hash-table-search-failed*)
                (not (eq? (car entry) 'function)))
            m3-args
            (let ((fs-node (caddr entry)))
              (if (and (pair? fs-node) (eq? (car fs-node) 'formals))
                  (do-expand (cdr fs-node))
                  m3-args))))))

;; Return-value variable renaming for procedure codegen.
;; Maps the procedure's own name (symbol) to a _result-suffixed symbol
;; so that the return-value VAR does not shadow the PROCEDURE name,
;; enabling recursive calls.  See procedure-compilation.tex lines 596-608.
;; Set during do-m3-procedure!, cleared after.
(define *procedure-return-name* #f)   ;; symbol: the procedure's own name
(define *procedure-return-result* #f) ;; symbol: the _result-suffixed name

;; Procedure signatures to export in the .i3 file.
;; Set by the driver before calling do-m3!.
(define *procedure-interface-sigs* "")
;; Struct type names used in procedure signatures (for .i3 TYPE decls).
(define *procedure-interface-struct-types* '())

;; Register a struct type and all nested struct types it references.
;; Ensures that if a procedure formal uses struct rect whose field
;; origin is struct point, both rect and point appear in the .i3.
;; Also handles struct types nested inside array element types.
(define (m3-register-procedure-struct-type! sname)
  (if (not (member sname *procedure-interface-struct-types*))
      (begin
        (set! *procedure-interface-struct-types*
              (cons sname *procedure-interface-struct-types*))
        ;; Recursively register struct types referenced by fields.
        (let ((sd (lookup-struct-decl sname)))
          (if (structdecl? sd)
              (for-each
               (lambda (fd)
                 (let ((ty (get-decl1-type fd)))
                   (cond ((struct-type? ty)
                          (m3-register-procedure-struct-type!
                           (struct-type-name ty)))
                         ((array-type? ty)
                          (m3-register-procedure-array-structs!
                           ty)))))
               (cddr sd)))))))

;; Walk an array type and register struct types in its element type.
(define (m3-register-procedure-array-structs! ty)
  (let ((elem (array-elemtype ty)))
    (cond ((struct-type? elem)
           (m3-register-procedure-struct-type! (struct-type-name elem)))
          ((array-type? elem)
           (m3-register-procedure-array-structs! elem)))))

;; Collect UInt/SInt imports needed by struct field types in the .i3 file.
;; These structs are declared in the .i3 via *procedure-interface-struct-types*.
(define (m3-collect-struct-field-imports)
  (let ((result '()))
    (for-each
     (lambda (sname)
       (let ((sd (lookup-struct-decl sname)))
         (if (structdecl? sd)
             (for-each
              (lambda (fd)
                (let* ((ty  (get-decl1-type fd))
                       (imp (m3-map-declbuild (base-type ty))))
                  (if (and imp (not (member imp result)))
                      (set! result (cons imp result)))))
              (cddr sd)))))
     *procedure-interface-struct-types*)
    result))

;; Check if a return type represents a proper procedure (no return).
(define (void-return-type? rt)
  (or (null? rt)
      (and (pair? rt) (eq? (car rt) 'void-type))))

;; CHP-3: insert EVAL statements for unused frame/bindings formals.
;; Preserves the uniform calling convention while avoiding M3 warnings.
(define (m3-suppress-unused-formals proc-text)
  (if (not (chp3-mode?))
      proc-text
      (let* ((needs-frame   (not (CitTextUtils.HaveSub proc-text "frame.")))
             (needs-bindings (not (CitTextUtils.HaveSub proc-text "bindings.")))
             (eval-line (cond
                         ((and needs-frame needs-bindings)
                          "    EVAL frame; EVAL bindings;\n")
                         (needs-frame   "    EVAL frame;\n")
                         (needs-bindings "    EVAL bindings;\n")
                         (else #f))))
        (if (not eval-line)
            proc-text
            ;; Insert after the first "  BEGIN\n"
            (let ((pos (CitTextUtils.FindText proc-text "  BEGIN\n")))
              (if (< pos 0)
                  proc-text
                  (let ((insert (+ pos (string-length "  BEGIN\n"))))
                    (string-append
                     (Text.Sub proc-text 0 insert)
                     eval-line
                     (Text.Sub proc-text insert
                               (- (string-length proc-text) insert))))))))))

;; Return the scratch variable prefix.  In process mode: "frame."
;; In CHP-3 procedure mode: "bindings." (via READONLY formal).
;; In FCSP procedure mode: "" (bare local variables).
(define (m3-scratch-prefix)
  (cond (*procedure-codegen-mode*
         (if (chp3-mode?) "bindings." ""))
        (else "frame.")))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; Procedure code generation.
;;
;; Compile a single-block procedure body to an M3 PROCEDURE declaration.
;; Input: text9 from compile! (a one-element list containing the single
;; block).  Output: M3 PROCEDURE text as a string.
;;
;; Unlike do-m3! (which emits Frame/Closure/Block/Build/Start for
;; processes), this emits a simple PROCEDURE with stack-local VARs.
;;

(define (do-m3-procedure! proc-name proc-formals proc-ret-type)
  ;;
  ;; proc-name     : string (the procedure's name)
  ;; proc-formals  : cast3fe formals node (not used yet for M3 formal
  ;;                 emission -- that comes in a later phase)
  ;; proc-ret-type : cast3fe return type (or '() for proper procedures)
  ;;
  ;; Assumes: text9 contains the compiled single-block result,
  ;;          *proposed-types* is populated from compile6!,
  ;;          *the-struct-tbl* is available.
  ;;
  (set! *procedure-codegen-mode* #t)
  ;;

  (let* ((the-blocks text9)
         (the-decls  (gen-decls the-blocks *proposed-types*))

         ;; CHP-3: scan procedure-internal declarations for concrete
         ;; integer widths and register them for the .imports file.
         ;; propose-types! may have widened temporaries beyond the
         ;; original declared widths (e.g., UInt6 → UInt7 for carry).
         (_proc-imports
          (if (chp3-mode?)
              (for-each
               (lambda (v)
                 (if (and (pair? v) (eq? (get-stmt-type v) 'var1))
                     (let ((ty (get-var1-type v)))
                       (if (and (integer-type? ty)
                                (let ((w (cadddr ty)))
                                  (and (number? w) (integer? w) (> w 0))))
                           (let* ((w (cadddr ty))
                                  (entry (if (eq? (caddr ty) #t)
                                             (cons 'SInt w)
                                             (cons 'UInt w))))
                             (if (not (member entry *procedure-signature-imports*))
                                 (set! *procedure-signature-imports*
                                       (cons entry *procedure-signature-imports*))))))))
               the-decls)
              #f))

         ;; Build scope map: all variables are block scope (bare names).
         ;; No ports, no process scope, no parallel-dummy.
         (scope-tbl  (make-hash-table 100 atom-hash))
         (all-refs   (apply append (map find-referenced-vars the-blocks)))
         (_          (map (lambda (id)
                           (scope-tbl 'add-entry! id 'block))
                         all-refs))

         ;; Build minimal process context
         (symtab     (make-hash-table 100 atom-hash))
         (_          (map (lambda (d)
                           (let ((id   (get-var1-id d))
                                 (type (get-var1-type d)))
                             (symtab 'add-entry! id type)))
                         the-decls))

         ;; Empty cell-info (no ports)
         (cell-info  '())
         (port-tbl   (make-hash-table 1 atom-hash))

         ;; Constants table for dynamic constants.
         ;; Must use Text.Hash (not atom-hash) because
         ;; make-dynamic-constant! inserts string keys.
         (constants  (make-hash-table 16 Text.Hash))
         (arrays     (if *the-arr-tbl* *the-arr-tbl*
                         (make-hash-table 1 atom-hash)))

         (pc (make-proc-context
              symtab cell-info *the-struct-tbl*
              scope-tbl port-tbl constants arrays))

         ;; The single block.  text9 for a procedure is:
         ;;   ((goto START) (sequence (label START) ...stmts... (goto END)) (label END))
         ;; We want the second element (the actual block with statements).
         (blk (cadr the-blocks))
         (the-code (cdr blk))  ;; strip the 'sequence tag

         ;; Variable declarations
         (v1s  (map make-var1-decl
                    all-refs
                    (map (lambda (id)
                           (let ((r (symtab 'retrieve id)))
                             (if (eq? r '*hash-table-search-failed*)
                                 '(integer #f #f () ())
                                 r)))
                         all-refs)))

         ;; M3 identifier for procedure name
         (m3-name (m3-ident (if (string? proc-name)
                                (string->symbol proc-name)
                                proc-name)))
         )

    ;; Build the output
    (define wx (Wx.New))
    (define (w . x) (Wx.PutText wx (apply string-append x)))

    ;; PROCEDURE header with formals
    (w "PROCEDURE " m3-name "(")
    ;; CHP-3: first formals are frame (for intrinsics) and bindings (scratch Mpz pool)
    (if (chp3-mode?)
        (w "frame : Process.Frame; READONLY bindings : CastChpBindings.T"))
    ;; Emit formal parameters from cast3fe formals node
    ;; Format: (formals (formal "x" type) ...) or
    ;;         (formals (formal "x" dir type) ...)
    (if (and (pair? proc-formals)
             (eq? (car proc-formals) 'formals))
        (let loop ((fs (cdr proc-formals)) (first (not (chp3-mode?))))
          (if (not (null? fs))
              (let* ((f (car fs))
                     (fname (cadr f))
                     (rest (cddr f))
                     ;; Determine direction and type
                     (dir (cond ((null? rest) 'in)
                                ((and (symbol? (car rest))
                                      (memq (car rest) '(- + +-)))
                                 (car rest))
                                (else 'in)))
                     (ftype-raw (cond ((null? rest) '())
                                      ((memq (car rest) '(- + +-))
                                       (if (pair? (cdr rest)) (cadr rest) '()))
                                      (else (car rest))))
                     (sym (if (string? fname)
                              (string->symbol fname) fname))
                     (m3id (m3-ident sym))
                     ;; Signature type from the func-def formal.
                     ;; Formals arrive pre-converted to cspc format.
                     ;; Bounded types (bits[N], bool, arrays, structs):
                     ;;   use the declared type — it's the contract.
                     ;; Unbounded types (nat, int) — cspc format (integer #f S () ()):
                     ;;   use the pipeline's proposed type — the pipeline
                     ;;   narrows unbounded→concrete for the 30-50X win.
                     (is-unbounded (and (pair? ftype-raw)
                                       (or (memq (car ftype-raw)
                                                 '(nat-unbounded int-unbounded))
                                           (and (eq? (car ftype-raw) 'integer)
                                                (null? (cadddr ftype-raw))))))
                     (cspc-type (if (and (pair? ftype-raw) (not is-unbounded))
                                    ftype-raw
                                    #f))
                     (proposed (if *proposed-types*
                                   (*proposed-types* 'retrieve sym)
                                   '*hash-table-search-failed*))
                     ;; VALUE params (-): use pipeline proposed type
                     ;; (assignability handles width differences).
                     ;; VAR params (+ and +-): use declared type for bounded
                     ;; types.  The process body's declared variables use the
                     ;; same declared width, ensuring type equality at call
                     ;; sites.  For unbounded types, use pipeline proposed.
                     (is-var (memq dir '(+ +-)))
                     (m3t (cond
                           ;; Array or open-array type: always use declared
                           ((and cspc-type (pair? cspc-type)
                                 (memq (car cspc-type) '(array open-array)))
                            (if (eq? (car cspc-type) 'array)
                                (m3-register-procedure-array-structs! cspc-type))
                            (m3-type cspc-type))
                           ;; Struct type: use M3 RECORD type
                           ((and cspc-type (pair? cspc-type)
                                 (struct-type? cspc-type))
                            (m3-register-procedure-struct-type!
                             (struct-type-name cspc-type))
                            (m3-type cspc-type))
                           ;; Boolean type: always CspBoolean.T
                           ((and cspc-type (pair? cspc-type)
                                 (boolean-type? cspc-type))
                            "CspBoolean.T")
                           ;; VAR param with bounded declared type: use declared
                           ;; so it matches the process body's declared variable.
                           ((and is-var cspc-type (pair? cspc-type)
                                 (integer-type? cspc-type)
                                 (number? (cadddr cspc-type)))
                            (m3-type cspc-type))
                           ;; VALUE param or unbounded: use pipeline proposed
                           ((not (eq? proposed '*hash-table-search-failed*))
                            (m3-type proposed))
                           ;; Fallback: declared type
                           ((and cspc-type (pair? cspc-type)
                                 (integer-type? cspc-type))
                            (m3-type cspc-type))
                           (else "Word.T"))))
                (if (not first) (w "; "))
                ;; VAR for + and +- parameters
                (if (memq dir '(+ +-)) (w "VAR "))
                (w m3id " : " m3t)
                ;; CHP-3: register formal type for .imports and .i3
                (if (chp3-mode?)
                    (let ((imp (m3-type-string-to-import m3t)))
                      (if (and imp (not (member imp *procedure-signature-imports*)))
                          (set! *procedure-signature-imports*
                                (cons imp *procedure-signature-imports*)))
                      (if (and imp (not (member imp *procedure-i3-imports*)))
                          (set! *procedure-i3-imports*
                                (cons imp *procedure-i3-imports*)))))
                ;; CHP-3: hidden length param after open-array formal
                (if (and (chp3-mode?) cspc-type (pair? cspc-type)
                         (eq? (car cspc-type) 'open-array))
                    (w "; "
                       (m3-ident (string->symbol
                                  (string-append (symbol->string sym) "__len")))
                       " : INTEGER"))
                (loop (cdr fs) #f)))))
    (w ")")
    ;; Return type — always use declared type (the contract).
    (if (not (void-return-type? proc-ret-type))
        (let* ((is-unbounded (and (pair? proc-ret-type)
                                  (memq (car proc-ret-type)
                                        '(nat-unbounded int-unbounded))))
               (ret-sym (if (string? proc-name)
                            (string->symbol proc-name) proc-name))
               (ret-proposed (if *proposed-types*
                                 (*proposed-types* 'retrieve ret-sym)
                                 '*hash-table-search-failed*))
               ;; Return type is already in cspc format (lowered by cast3c-driver).
               (ret-cspc (if (pair? proc-ret-type)
                             proc-ret-type
                             #f))
               (ret-m3 (cond
                        ;; Struct return: use M3 RECORD type
                        ((and ret-cspc (pair? ret-cspc)
                              (struct-type? ret-cspc))
                         (let ((sn (struct-type-name ret-cspc)))
                           (m3-register-procedure-struct-type! sn)
                           (m3-type ret-cspc)))
                        ;; Boolean return: use CspBoolean directly
                        ((and ret-cspc (pair? ret-cspc)
                              (boolean-type? ret-cspc))
                         "CspBoolean.T")
                        ;; Integer return (bounded or unbounded): declared type
                        ((and ret-cspc (pair? ret-cspc)
                              (integer-type? ret-cspc))
                         (m3-type ret-cspc))
                        ;; Fallback: pipeline proposed
                        ((not (eq? ret-proposed '*hash-table-search-failed*))
                         (m3-type ret-proposed))
                        ;; Fallback: declared type
                        ((and ret-cspc (pair? ret-cspc)
                              (integer-type? ret-cspc))
                         (m3-type ret-cspc))
                        (else "Word.T"))))
          (w " : " ret-m3)
          ;; CHP-3: register return type for .i3 imports
          (if (chp3-mode?)
              (let ((imp (m3-type-string-to-import ret-m3)))
                (if imp
                    (begin
                      (if (not (member imp *procedure-signature-imports*))
                          (set! *procedure-signature-imports*
                                (cons imp *procedure-signature-imports*)))
                      (if (not (member imp *procedure-i3-imports*))
                          (set! *procedure-i3-imports*
                                (cons imp *procedure-i3-imports*)))))))))
    (w " =" dnl)

    ;; VAR section — exclude parameters (they're formals)
    ;; Include hidden __len params for open-array formals.
    (let* ((param-ids (if (and (pair? proc-formals)
                               (eq? (car proc-formals) 'formals))
                          (apply append
                            (map (lambda (f)
                                   (let* ((fn (cadr f))
                                          (sym (if (string? fn)
                                                   (string->symbol fn) fn))
                                          (rest (cddr f))
                                          (ftype (cond
                                                  ((null? rest) #f)
                                                  ((and (symbol? (car rest))
                                                        (memq (car rest) '(- + +-)))
                                                   (if (pair? (cdr rest)) (cadr rest) #f))
                                                  (else (car rest)))))
                                     (if (and (pair? ftype)
                                              (eq? (car ftype) 'open-array))
                                         (list sym
                                               (string->symbol
                                                (string-append
                                                 (symbol->string sym) "__len")))
                                         (list sym))))
                                 (cdr proc-formals)))
                          '()))
           (var-decls (filter (lambda (v)
                                (and (not (null? (get-var1-type v)))
                                     (not (member (get-var1-id v) param-ids))))
                              v1s)))
      (w "  VAR" dnl)
      ;; Scratch variables for dynamic int operations.
      ;; CHP-3: scratch comes via READONLY bindings formal, not local VARs.
      (if (not (chp3-mode?))
          (w "    a, b, c : DynamicInt.T;" dnl))
      ;; Also exclude array-typed and open-array-typed variables that
      ;; are formal parameters (they appear as formals, not local VARs)
      (let* ((non-array-vars
              (filter (lambda (v)
                        (let ((ty (get-var1-type v)))
                          (not (and (pair? ty)
                                    (memq (car ty) '(array open-array))
                                    (member (get-var1-id v) param-ids)))))
                      var-decls))
             ;; Return variable must use declared return type, not pipeline.
             ;; The procedure signature uses the declared type; RETURN must match.
             ;; Rename the return-value variable with _result suffix to avoid
             ;; shadowing the PROCEDURE name (enables recursive calls).
             ;; See procedure-compilation.tex lines 596-608.
             (ret-sym (if (string? proc-name)
                          (string->symbol proc-name) proc-name))
             (ret-result-sym (if (not (void-return-type? proc-ret-type))
                                 (string->symbol
                                  (string-append
                                   (symbol->string ret-sym) "_result"))
                                 #f))
             ;; Return type is already in cspc format (lowered by cast3c-driver).
             (ret-decl-type (if (and (not (void-return-type? proc-ret-type))
                                     (pair? proc-ret-type))
                                proc-ret-type
                                #f)))
        ;; Set globals for body compilation to redirect assignments.
        (set! *procedure-return-name* (if ret-result-sym ret-sym #f))
        (set! *procedure-return-result* ret-result-sym)
        (for-each
         (lambda (v)
           (let* ((id (get-var1-id v))
                  (ty (get-var1-type v))
                  (m3t (if (and (eq? id ret-sym) ret-decl-type)
                           (m3-type ret-decl-type)
                           (m3-type ty)))
                  ;; Rename the return-value variable
                  (m3id (if (and ret-result-sym (eq? id ret-sym))
                            (m3-ident ret-result-sym)
                            (m3-ident id))))
             (w "    " m3id " : " m3t ";" dnl)))
         non-array-vars)))

    ;; BEGIN
    (w "  BEGIN" dnl)
    ;; Initialize scratch variables.
    ;; CHP-3: scratch comes via bindings formal, not local allocation.
    (if (not (chp3-mode?))
        (w "    a := Mpz.New(); b := Mpz.New(); c := Mpz.New();" dnl))
    ;; Initialize DynamicInt and wide-int LOCAL variables.
    ;; Skip formal parameters — they are initialized by the caller.
    (let ((p-ids (if (and (pair? proc-formals)
                          (eq? (car proc-formals) 'formals))
                     (map (lambda (f)
                            (let ((fn (cadr f)))
                              (if (string? fn) (string->symbol fn) fn)))
                          (cdr proc-formals))
                     '())))
      (for-each
       (lambda (v)
         (if (pair? v)
             (let ((id (get-var1-id v))
                   (ty (get-var1-type v)))
               (if (and (pair? ty) (not (null? ty))
                        (not (member id p-ids))
                        (or (m3-dynamic-int-type? ty)
                            (m3-wide-int-type? ty)))
                   (let ((m3id (if (and *procedure-return-name*
                                        (eq? id *procedure-return-name*))
                                   (m3-ident *procedure-return-result*)
                                   (m3-ident id))))
                     (w "    " m3id " := Mpz.New();" dnl))))))
       v1s))

    ;; Body statements
    (let ((writer (indent-writer (suffix-writer w "") "    ")))
      ;; Strip label/goto wrappers from the single block
      (for-each
       (lambda (stmt)
         (let ((stype (if (pair? stmt) (car stmt) #f)))
           (cond
            ;; Skip label and goto nodes (bookends from pass 7)
            ((eq? stype 'label) #f)
            ((eq? stype 'goto) #f)
            ;; Skip var1 nodes (already emitted in VAR section)
            ((eq? stype 'var1) #f)
            ;; Compile real statements
            (else
             (m3-compile-write-stmt writer pc stmt)))))
       the-code))

    ;; RETURN and END
    (if (not (void-return-type? proc-ret-type))
        (let ((result-id (m3-ident *procedure-return-result*)))
          (w "    RETURN " result-id ";" dnl)))
    (w "  END " m3-name ";" dnl)

    (set! *procedure-codegen-mode* #f)
    (set! *procedure-return-name* #f)
    (set! *procedure-return-result* #f)

    ;; Collect dynamic constant declarations generated during codegen
    ;; and prepend them as module-level VARs before the PROCEDURE.
    (let* ((ckeys (constants 'keys))
           (cvals (constants 'values))
           (const-decls
            (if (null? ckeys) ""
                (apply string-append
                       (map m3-gen-constant-init ckeys cvals))))
           (proc-text
            (m3-suppress-unused-formals (Wx.ToText wx))))
      (string-append const-decls proc-text))))

(define (do-m3!)
  ;;
  ;; This is the main entry point for Modula-3 code generation.  We
  ;; assume that the whole compiler front-end has run (through
  ;; compile9!) and generated its results in text9.
  ;;
  ;; Here we generate the Modula-3 code for the process and write the
  ;; output into the appropriate .i3 and .m3 files.  We also edit the
  ;; m3makefile to include these files as necessary.
  ;;
  
  (set! *stage* 'do-m3!)
  (let* ((the-blocks text9)
         (cell-info  *cellinfo*)
         (port-tbl   *the-prt-tbl*)
         (the-decls  (gen-decls the-blocks *proposed-types*))
         (root       (m3-ident (string->symbol *the-proc-type-name*)))
         (i3fn       (string-append (build-dir) root ".i3"))
         (i3wr       (FileWr.Open i3fn))
         (di3fn      (string-append (build-dir) "CspDebug" ".i3"))
         (di3wr      (FileWr.Open di3fn))
         (m3fn       (string-append (build-dir) root ".m3"))
         (m3wr       (FileWr.Open m3fn))
         (ipfn       (string-append (build-dir) root ".imports"))
         (ipwr       (FileWr.Open ipfn))
         (fork-counts (get-fork-label-counts the-blocks))
         (the-scopes (m3-make-scope-map the-blocks the-decls cell-info))

         (m3-port-data-intfs
          (filter (lambda (x) x)
                  (uniq equal?
                        (map m3-convert-port-type-build
                             (map get-port-def-type
                                  (port-tbl 'values))))))

         (m3-port-chan-intfs
          (set-union
;;           (map node->uint-intf
           (filter (lambda(pt)(eq? 'Node (car pt))) m3-port-data-intfs)
           ;;)

           ;; CHP-3: BoolChan, RecordChan are their own types (no Chan suffix)
           (filter (lambda(pt)(eq? 'BoolChan   (car pt))) m3-port-data-intfs)
           (filter (lambda(pt)(eq? 'RecordChan (car pt))) m3-port-data-intfs)

           (map (lambda(pt)(cons (symbol-append (car pt) 'Chan)
                                 (cdr pt)
                                 ))

                (filter (lambda(pt)(and (not (eq? 'Node       (car pt)))
                                       (not (eq? 'BoolChan   (car pt)))
                                       (not (eq? 'RecordChan (car pt)))))
                        m3-port-data-intfs))))

         (m3-var-intfs
          (filter
           identity
           (uniq equal?
                 (if (chp3-mode?)
                     ;; CHP-3: include plain-number widths (not just bigints).
                     ;; m3-map-declbuild rejects non-bigint widths because FCSP
                     ;; generates UInt modules from templates, not .imports.
                     ;; For CHP-3, all concrete widths must be in .imports.
                     (map (lambda (ty)
                            (if (and (integer-type? ty)
                                     (let ((w (cadddr ty)))
                                       (or (bigint? w)
                                           (and (number? w) (integer? w) (> w 0)))))
                                (let ((w (cadddr ty)))
                                  (if (eq? (caddr ty) #t)
                                      (cons 'SInt w)
                                      (cons 'UInt w)))
                                #f))
                          (map array-base-type
                               (map get-decl1-type
                                    (map get-var1-decl1 the-decls))))
                     ;; FCSP: original behavior (bigint widths only)
                     (map m3-map-declbuild
                          (map array-base-type
                               (map get-decl1-type
                                    (map get-var1-decl1 the-decls))))))))

         ;; find the necessary interfaces from struct declarations:
         (sdecls    *the-struct-decls*)
         (sfields   (apply append (map cddr sdecls)))
         (sbases    (map base-type (map get-decl1-type sfields)))
         (m3-struct-intfs
          (filter identity
            (if (chp3-mode?)
                ;; CHP-3: m3-map-declbuild returns #f for non-bigint widths.
                ;; Use the same explicit width handling as m3-var-intfs.
                (map (lambda (ty)
                       (if (and (integer-type? ty)
                                (let ((w (cadddr ty)))
                                  (or (bigint? w)
                                      (and (number? w) (integer? w) (> w 0)))))
                           (let ((w (cadddr ty)))
                             (if (eq? (caddr ty) #t)
                                 (cons 'SInt w)
                                 (cons 'UInt w)))
                           #f))
                     sbases)
                ;; FCSP: original behavior
                (map m3-map-declbuild sbases))))

         ;; all-intfs0 is all the types we need to generate interfaces for
         (all-intfs0 (set-union m3-port-data-intfs
                                m3-var-intfs
                                m3-port-chan-intfs
                                m3-struct-intfs
                                ;; CHP-3: include types from procedure formals
                                (if (chp3-mode?) *procedure-signature-imports* '())))

         ;; Ops modules: needed for struct pack/unpack (UIntNOps, SIntNOps),
         ;; signed-type sign extension (SIntNOps.SignExtend), and arithmetic
         ;; on pipeline-widened types (e.g., bits[8]*bits[8] → UInt10).
         ;; Include Ops for all types in all-intfs0 to cover widths that
         ;; the cspc pipeline introduces during type promotion.
         (all-intfs  (set-union all-intfs0 (ops-intfs all-intfs0)))

         ;; remove var1s and clean  up blocks
         (the-varfree-blocks (map filter-out-var1s the-blocks))
         (the-exec-blocks (remove-empty-blocks the-varfree-blocks))
         )

    (set! *the-decls* the-decls)
    (set! *the-var-intfs* m3-var-intfs)
    (set! text10 the-exec-blocks)

    ;; CHP-3: Generate record Type modules and channel instantiations
    ;; for any record-typed ports (RecordChan entries in m3-port-data-intfs).
    (if (chp3-mode?)
        (for-each
         (lambda (intf)
           (if (eq? 'RecordChan (car intf))
               (let* ((rec-name (cdr intf))
                      (rec-sym (if (string? rec-name)
                                   (string->symbol rec-name) rec-name))
                      (sd (*the-struct-tbl* 'retrieve rec-sym)))
                 (if (not (eq? sd '*hash-table-search-failed*))
                     (let* ((type-mod (m3-gen-record-from-registry
                                       rec-name
                                       (struct-tbl-entry-to-registry rec-sym sd)
                                       (build-dir)))
                            (ns (m3-safe-name (if (symbol? rec-name)
                                                  (symbol->string rec-name) rec-name)))
                            (chan-mod (string-append "struct_" ns "_Chan"))
                            (chan-i3 (string-append (build-dir) chan-mod ".i3"))
                            (chan-m3 (string-append (build-dir) chan-mod ".m3")))
                       ;; Generate Channel instantiation
                       (let ((cwr (FileWr.Open chan-i3)))
                         (Wr.PutText cwr
                           (string-append
                            "(*generated by cast3c*)" dnl
                            "INTERFACE " chan-mod " = Channel("
                            type-mod ") END " chan-mod "." dnl))
                         (Wr.Close cwr))
                       (let ((cwr (FileWr.Open chan-m3)))
                         (Wr.PutText cwr
                           (string-append
                            "(*generated by cast3c*)" dnl
                            "MODULE " chan-mod " = Channel("
                            type-mod ", CspDebug) END " chan-mod "." dnl))
                         (Wr.Close cwr)))))))
         m3-port-data-intfs))

    (dis "do-m3! : m3-port-data-intfs : " m3-port-data-intfs dnl)
    (dis "do-m3! : m3-port-chan-intfs : " m3-port-chan-intfs dnl)
    (dis "do-m3! : m3-var-intfs       : " m3-var-intfs dnl)
    (dis "do-m3! : all-intfs          : " all-intfs dnl)
    
;;    (write-m3overrides!)
;;    (write-m3makefile-header!)

    ;; prepare needed custom interfaces

    (set! *ai* all-intfs)

    (let ((bld-intfs (uniq equal? (map node->uint-intf all-intfs))))
      (dis "tobuild : " bld-intfs dnl)
      (Wr.PutText ipwr (stringify bld-intfs))
;;      (map (curry m3-make-intf mkfile-write) bld-intfs)
      )


    ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
    ;;
    ;; writers for the process files
    
    (define (intf . x) (Wr.PutText i3wr (apply string-append x)))
    (define (modu . x) (Wr.PutText m3wr (apply string-append x)))
    (define (impo . x) (Wr.PutText ipwr (apply string-append x)))
    ;; interface file
    
    (intf "INTERFACE " root ";" dnl dnl)
    (intf "(*" dnl
          "FINGERPRINT " (fingerprint-string (stringify *cell*))  dnl
          "*)" dnl
          dnl
          )

    (m3-write-debug-template di3wr)
    
    ;; CHP-3: .i3 imports include only types visible in the .i3 file:
    ;; - Chan/Node types for port parameters (not bare UInt/SInt)
    ;; - Procedure formal/return types (*procedure-i3-imports*)
    ;; - Struct field types for .i3-exported structs
    ;; Internal variable types go only in the .m3 (via all-intfs).
    (m3-write-imports intf (let ((i3-port-intfs
                                  ;; Filter out bare UInt/SInt from port-chan-intfs;
                                  ;; keep only Chan/Node/BoolChan/RecordChan entries.
                                  (filter (lambda (i)
                                            (not (member (car i) '(UInt SInt))))
                                          m3-port-chan-intfs)))
                             (set-union i3-port-intfs
                                        (if (chp3-mode?)
                                            (set-union
                                             *procedure-i3-imports*
                                             (m3-collect-struct-field-imports))
                                            '()))))

    (intf "CONST Brand    = \"" root "\";" dnl
          dnl)

    (m3-write-build-decl intf cell-info)

    (m3-write-start-decl intf cell-info)

    ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

    (modu "MODULE " root ";" dnl dnl)
    (modu "(*" dnl
          "FINGERPRINT " (fingerprint-string (stringify *cell*))  dnl
          "*)" dnl
          dnl
          )

    (m3-write-imports    modu all-intfs)
    (modu "IMPORT Mpz;" dnl
          dnl)



    (m3-write-proc-public-frame-decl
     intf 
     port-tbl the-exec-blocks cell-info the-decls  fork-counts)
    
    (m3-write-proc-private-frame-decl
     modu
     port-tbl the-exec-blocks cell-info the-decls  fork-counts)
    
    (m3-write-block-decl      modu)
    (m3-write-closure-decl    modu)

    (let ((pc (make-proc-context
                         (m3-make-symtab the-decls *the-arr-tbl*)
                         cell-info
                         (make-object-hash-table get-struct-decl-name
                                                 (find-structdecls the-blocks))
                         the-scopes
                         (make-port-table cell-info)
                         (make-hash-table 100 Text.Hash)
                         *the-arr-tbl*
                         )))
      (set! *proc-context* pc)

      ;; Generate inline struct declarations.
      ;; CHP-3: skip structs that have generated Type modules.
      (let ((structs (find-structdecls the-blocks)))
        (let ((to-gen (if (chp3-mode?)
                          (filter (lambda (sd)
                                    (let ((sn (cadr sd)))
                                      (not (assoc (string-append
                                                   "(structure #f "
                                                   (if (symbol? sn) (symbol->string sn) "?")
                                                   ")")
                                                  *generated-type-modules*))))
                                  structs)
                          structs)))

          (map (yrruc modu dnl) (map (curry m3-convert-structdecl pc) to-gen))))

      (m3-write-build-defn      modu
                                cell-info the-exec-blocks the-decls fork-counts
                                *the-arr-tbl*
                                pc)
      (m3-write-start-defn      modu
                                cell-info the-exec-blocks pc)
      (m3-write-blocks          modu the-exec-blocks pc)

      (map modu
           (map m3-gen-constant-init 
                ((pc-constants pc) 'keys)
                ((pc-constants pc) 'values)
                )
           )
    );;tel

    ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
    
    ;; Struct TYPE declarations needed by procedure signatures
    (if (not (null? *procedure-interface-struct-types*))
        (begin
          (intf dnl "(* Struct types used by procedures *)" dnl)
          (for-each
           (lambda (sname)
             (let ((sd (lookup-struct-decl sname)))
               (if (structdecl? sd)
                   (intf (m3-convert-structdecl-type-only sd) dnl))))
           *procedure-interface-struct-types*)))
    ;; Procedure signatures (if any procedures were compiled)
    (if (> (string-length *procedure-interface-sigs*) 0)
        (intf dnl "(* Compiled procedures *)" dnl
              *procedure-interface-sigs* dnl))
    (intf dnl "END " root "." dnl)

    (modu dnl "BEGIN END " root "." dnl)
    
    (Wr.Close di3wr)
    (Wr.Close i3wr)
    (Wr.Close m3wr)
    (Wr.Close ipwr)
    
    );;*tel
  
    
;;  (write-m3makefile-footer!)
  )

(define (m3-gen-constant-init m3-ident bigint)
  (sa "VAR "
      m3-ident " := Mpz.InitScan(\"" (number->string bigint 16) "\", 16);" dnl)
  )

(define (m3-make-symtab the-decls the-arrays)
  ;; at this point, the-decls contains declarations that are stripped
  ;; of their arrays, so we rebuild them from the array-decls
  (define tbl (make-hash-table 100 atom-hash))

  
  (map (lambda(v1)(tbl 'add-entry!
                       (get-var1-id v1)
                       (get-var1-type v1)))
       the-decls)
  tbl
  )

(define (find-decl decls id)
  (cond ((null? decls) #f)
        ((eq? id (get-var1-id (car decls))) (car decls))
        (else (find-decl (cdr decls) id)))
  )


;; the below is unused
(define (m3-write-node-intf mkfile-write intf-width)
  (let* ((inm (sa "Node" (number->string intf-width)))
         (iwr (FileWr.Open (sa (build-dir) inm ".i3"))))
    
    (define (w . x) (Wr.PutText iwr (apply string-append x)))

    (mkfile-write "Smodule (\"" inm "\")" dnl)
    
    (w "INTERFACE " inm ";" dnl)
    (w dnl
       "TYPE T = RECORD END;" dnl ;; what do we want here?
       dnl)
    (w "END " inm "." dnl)
    (Wr.Close iwr)
    )
  )

(define (find-filepaths dir pat)
  ;; find files in the directory matching the regex pattern pat
  ;; return them with the full relative path
  (let ((files (FileFinder.Find dir pat)))
    (map (curry string-append dir) files)
    )
  )

(define (m3-clear-build-area!)
  (define (clear)
    (map FS.DeleteFile (find-filepaths (build-dir) "^[^.]")))
  (define attempt
    (unwind-protect
     (clear)
     (lambda()'ok)
     (begin
       (dis "m3-clear-build-area! : warning : couldn't delete all files" dnl)
       (lambda()'fail)
       )
     )
    )
  (attempt)
  )

(define *imports-extension* "imports")

(define (derive-mod-name imp-fn)
  (let* ((len       (Text.Length imp-fn))
         (pfx-len   (Text.Length (build-dir)))
         (sfx-len   (+ 1 (Text.Length *imports-extension*))))
    (Text.Sub imp-fn pfx-len (- len pfx-len sfx-len))
    )
  )

(define (m3-write-makefile!)

  (define (mkfile-write . text)
    (apply (curry append-text (sa (build-dir) "/m3makefile")) text)
    )
  
  ;; scan build directory for .imports files
  ;; write the m3makefile
  (let* ((im-files  (find-filepaths
                     (build-dir)
                     (sa "\\." *imports-extension* "$")))
         ;; the imports files
         
         (mod-nams  (map derive-mod-name im-files))
         ;; derive module names from the imports files
         
         (im-data   (map read-importlist im-files))
         ;; load the actual imports we need to build
         
         (all-ims   (uniq equal? (apply append im-data)))
         ;; and this is the cleaned up list of import interfaces to build
         
         )
    
    (dis "m3-write-makefile : im-files : " (stringify im-files) dnl)
    (dis "m3-write-makefile : all-ims  : " all-ims dnl)

    ;; write m3overrides
    (write-m3overrides!)

    ;; and now the m3makefile
    (write-m3makefile-header!)

    ;; make code for the requested types, as well as the m3makefile entries
    (map (curry m3-make-intf mkfile-write) all-ims) 

    ;; record the modules we need to compile
    (map (lambda(root)
           (mkfile-write "Smodule (\"" root "\")" dnl))
         mod-nams)

    ;; close out the m3makefile
    (write-m3makefile-footer!)
    )

  'ok
  )

(define (do-compile-m3! nm . x)
  ;;
  ;; This is a helper routine that runs the entire compiler for a single
  ;; process.
  ;;
  ;; -- It first loads the process data from disk using loaddata1!
  ;; 
  ;; -- Then, it runs the compiler front end using compile!
  ;;
  ;; -- Next, it writes debug info in the form of .text9.scm
  ;;
  ;; -- Finally, it runs the code-generation stage that this file is mostly
  ;; dedicated to.
  ;;
  (let* ((modname   (loaddata0! nm))
         (loaded-fp (fingerprint-string (stringify *cell*)))
         (old-fp    (FingerprintFinder.Find (sa (build-dir) "/" modname ".m3")))
         )

    (cond ((and (not (null? old-fp))
                (equal? loaded-fp old-fp)
                (or (null? x) (not eq? 'force (car x)))
                )
           (dis go-grn-bold-term
                "=========  ALREADY UP-TO-DATE : " modname " , SKIPPING"
                reset-term
                dnl
                dnl)
           'skip)

          (else
           (set! *stage* 'loaddata!)
           (loaddata1!)
           (compile!)
           (write-object (sa (build-dir) "/" modname ".text9.scm") text9)
           (do-m3!)
           ;;(pickle-globals! (sa (build-dir) "/" modname))
           'ok)
           
          );;dnoc
    );;*tel
  )

(define (restore-session! modname)
  (unpickle-globals! (sa (build-dir) "/" modname)))

(define (compile-csp! . x)
  ;;(m3-clear-build-area!)
  (map do-compile-m3! x)
  (m3-write-makefile!)
  (done-banner)
  'ok
  )

(define (test!)
  (reload)

  (compile-csp! "tests/first_proc_false.scm" "tests/first_proc_true.scm")

  )

(define (m3-write-main! builder-text)
  ;;
  ;; write the simulator Main: the entry point of the compiled program
  ;;
  (let ((mwr (FileWr.Open (sa (build-dir) "SimMain.m3"))))

    (define (mw . x) (Wr.PutText mwr (apply string-append x)))

    (mw "MODULE SimMain EXPORTS Main;" dnl)
    (mw "IMPORT CspCompiledScheduler1 AS Scheduler;" dnl)
    (mw "" dnl)
    (mw "IMPORT Fmt;" dnl)
    (mw "IMPORT ParseParams;" dnl)
    (mw "IMPORT Stdio;" dnl)
    (mw "IMPORT SchemeM3;" dnl)
    (mw "IMPORT SchemeStubs;" dnl)
    (mw "IMPORT ReadLine, SchemeReadLine;" dnl)
    (mw "IMPORT Debug;" dnl)
    (mw "IMPORT Scheme;" dnl)
    (mw "IMPORT Pathname;" dnl)
    (mw "IMPORT Thread;" dnl)
    (mw "IMPORT TextSeq;" dnl)
    (mw "IMPORT CspSim;" dnl)
    (mw "IMPORT CspWorker;" dnl)
    (mw "IMPORT CspMaster;" dnl)
    (mw "IMPORT TextSet;" dnl)

    (mw dnl)

    (mw builder-text) ;; this may contain IMPORTs

    (mw dnl)

    (mw "<*FATAL Thread.Alerted*>" dnl)
    (mw "" dnl)
    (mw "PROCEDURE GetPaths(extras : TextSeq.T) : REF ARRAY OF Pathname.T = " dnl)
    (mw "  CONST" dnl)
    (mw "    fixed = ARRAY OF Pathname.T { \"require\", \"m3\" };" dnl)
    (mw "  VAR" dnl)
    (mw "    res := NEW(REF ARRAY OF Pathname.T, NUMBER(fixed) + extras.size());" dnl)
    (mw "  BEGIN" dnl)
    (mw "    FOR i := 0 TO NUMBER(fixed) - 1 DO" dnl)
    (mw "      res[i] := fixed[i]" dnl)
    (mw "    END;" dnl)
    (mw "    FOR i := NUMBER(fixed) TO extras.size() + NUMBER(fixed) - 1 DO" dnl)
    (mw "      res[i] := extras.remlo()" dnl)
    (mw "    END;" dnl)
    (mw "    RETURN res" dnl)
    (mw "  END GetPaths;" dnl)
    (mw "" dnl)
    (mw "VAR" dnl)
    (mw "  pp       := NEW(ParseParams.T).init(Stdio.stderr);" dnl)
    (mw "  doScheme := FALSE;" dnl)
    (mw "  extra    := NEW(TextSeq.T).init();" dnl)
    (mw "  mt       : CARDINAL := 0;" dnl)
    (mw "  greedy   : BOOLEAN;" dnl)
    (mw "  nondet   : BOOLEAN;" dnl)
    (mw "  eager    : BOOLEAN;" dnl)
    (mw "  worker   : BOOLEAN;" dnl)
    (mw "  workerId : CARDINAL;" dnl)
    (mw "  master   : BOOLEAN;" dnl)
    (mw "  cmd      : TEXT;" dnl)
    (mw "  nworkers : CARDINAL;" dnl)
    (mw "  theWorker: CspWorker.T := NIL;" dnl)
    (mw "" dnl)
    (mw "BEGIN" dnl)
    (mw "  " dnl)
    (mw "  TRY" dnl)
    (mw "    IF    pp.keywordPresent(\"-worker\") THEN" dnl)
    (mw "      master   := FALSE;" dnl)
    (mw "      worker   := TRUE;" dnl)
    (mw "      workerId := pp.getNextInt()" dnl)
    (mw "    ELSIF pp.keywordPresent(\"-master\") THEN" dnl)
    (mw "      master   := TRUE;" dnl)
    (mw "      worker   := FALSE;" dnl)
    (mw "      nworkers := pp.getNextInt();" dnl)
    (mw "      cmd      := pp.getNext()" dnl)
    (mw "    END;" dnl)
    (mw "    greedy := pp.keywordPresent(\"-greedy\");" dnl)
    (mw "    nondet := pp.keywordPresent(\"-nondet\");" dnl)
    (mw "    eager  := pp.keywordPresent(\"-eager\");" dnl)
    (mw "    IF pp.keywordPresent(\"-mt\") THEN" dnl
        "       mt := pp.getNextInt()" dnl
        "    END;" dnl)
    (mw "    doScheme := pp.keywordPresent(\"-scm\");" dnl)
    (mw "    pp.skipParsed();" dnl)
    (mw "    WITH n = NUMBER(pp.arg^) - pp.next DO" dnl)
    (mw "      FOR i := 0 TO n - 1 DO" dnl)
    (mw "        extra.addhi(pp.getNext())" dnl)
    (mw "      END" dnl)
    (mw "    END;" dnl)
    (mw "    pp.finish()" dnl)
    (mw "  EXCEPT" dnl)
    (mw "    ParseParams.Error => Debug.Error(\"Can't parse command line\")" dnl)
    (mw "  END;" dnl)
    (mw "" dnl)
    (mw "  (********************  BUILD THE SIMULATION  ********************)" dnl)
    (mw "" dnl)
    (mw "  IF    worker THEN" dnl)
    (mw "    theWorker := NEW(CspWorker.T).init(id := workerId, bld := BuildSimulation);" dnl)
    (mw "    theWorker.awaitInitialization();" dnl)
    (mw "    Scheduler.SchedulingLoop(mt, greedy, nondet, eager, theWorker)" dnl)
    (mw "  ELSIF master THEN" dnl)
    (mw "    NEW(CspMaster.T).init(nworkers := nworkers," dnl
        "                          bld      := BuildSimulation," dnl
        "                          cmd      := cmd," dnl
        "                          mt       := mt       ).run()" dnl)
    (mw "  ELSE" dnl)
    (mw "    BuildSimulation();" dnl)
    (mw "" dnl)
    (mw "    IF doScheme THEN" dnl)
    (mw "      SchemeStubs.RegisterStubs();" dnl)
    (mw "      TRY" dnl)
    (mw "        WITH scm = NEW(SchemeM3.T).init(GetPaths(extra)^) DO" dnl)
    (mw "          SchemeReadLine.MainLoop(NEW(ReadLine.Default).init(), scm)" dnl)
    (mw "        END" dnl)
    (mw "      EXCEPT" dnl)
    (mw "        Scheme.E(err) => Debug.Error(\"Caught Scheme.E : \" & err)" dnl)
    (mw "      END" dnl)
    (mw "    ELSE" dnl)
    (mw "      Scheduler.SchedulingLoop(mt, greedy, nondet, eager, NIL)" dnl)
    (mw "    END" dnl)
    (mw "  END;" dnl)
    (mw "" dnl) 
    (mw "END SimMain." dnl)

    (Wr.Close mwr)
    )

  (let ((swr (FileWr.Open (sa (build-dir) "sim.scm"))))
    (Wr.PutText swr
                (sa "(load \"" *m3utils* "/" *pkg-path* "/sim.scm\")" dnl
                    dnl)
                )
    (Wr.Close swr)
    )
  
 'ok
  )

(define (get-module-cellinfo mod-name)
  (caddr (read-importlist (sa mod-name ".scm"))))

(define (get-module-ports mod-name)
  (caddddr (get-module-cellinfo mod-name)))

(define ppp #f)

(define (m3-make-csp-port pdef)
  (set! ppp pdef)
  (let ((ptype (cadddr pdef)))
    (CspPort.New (get-port-id pdef)                       ;; name
                 
                 (convert-dir (port-direction pdef))      ;; direction
                 
                 (m3-make-csp-channel (get-port-channel pdef))
                 
                 )
    )
  )

(define (m3-get-module-ports mod-name)
  (let ((seq (init-seq 'CspPortSeq.T)))
    (map (curry seq 'addhi)
         (map m3-make-csp-port (get-module-ports mod-name)))
    seq
    )
  )

(define (m3-make-module-intf-tbl mod-lst)
  (let ((the-port-tbl
         (obj-method-wrap (new-modula-object 'TextCspPortSeqTbl.Default)
                           'TextCspPortSeqTbl.Default))

        (the-port-seqs
         (map (lambda(x)(x '*m3*)) (map m3-get-module-ports mod-lst)))
        )
    (dis "m3-make-module-intf-tbl : mod-lst : " mod-lst dnl)
    (the-port-tbl 'init 100)
    
    (dis "m3-make-module-intf-tbl : mod-lst       : " mod-lst dnl)
    (dis "m3-make-module-intf-tbl : the-port-seqs : " the-port-seqs dnl)
    (map (curry the-port-tbl 'put) mod-lst the-port-seqs)

    the-port-tbl
  )
)
  
(define (fingerprint-string str)
  ;;
  ;; A cryptographically secure "fingerprint" of a string.  From the
  ;; DECSRC Vesta software management system.  See the DECSRC Modula-3
  ;; documentation for more details.
  ;; 
  (let ((fp (Fingerprint.FromText str)))
    (number->string
     (apply +
            (map (lambda(x)(* (Math.pow 256 (car x)) (cdr x))) (cdar fp))))))

(define (fs type)
  ;; a little bit of interactive debugging help.
  ;; (fs '<stmt-type>) will list all statements of type <stmt-type>
  ;; in text9.
  (apply append (map (curry find-stmts type) text9))
  )
