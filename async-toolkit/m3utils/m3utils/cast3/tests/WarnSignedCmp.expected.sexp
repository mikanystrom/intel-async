(cast3-file
  (interface "WarnSignedCmp"
    (type-opaque "T" (process-type
        (port "R" + (boolean #f)))))
  (module "WarnSignedCmp" (exports "WarnSignedCmp")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 ())) (var-decl "b" (integer #f #t 8 ())) (sequence (assign (id a) 255) (assign (id b) 255) (send (id R) (== (id a) (id b)))))))))))
