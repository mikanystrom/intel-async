(cast3-file
  (interface "SbitsType"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #t 16 ()))
        (port "B" + (integer #f #t 16 ())))))
  (module "SbitsType" (exports "SbitsType")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #t 16 ())) (do
          (sequence (recv (id A) (id x)) (assign (id x) (+ (id x) 1)) (assign (id x) (- (id x) 1)) (assign (id x) (* (id x) 2)) (assign (id x) (not (id x))) (send (id B) (id x)))))))))))
