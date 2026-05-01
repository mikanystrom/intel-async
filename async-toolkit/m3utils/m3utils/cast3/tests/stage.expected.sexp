(cast3-file
  (interface "Stage"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "Stage" (exports "Stage")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 ())) (loop
          (seq (recv (id L) (id x)) (send (id R) (+ (id x) 1)))))))))))
