(cast3-file
  (interface "Accumulator"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 16 (0 65535)))
        (port "R" + (integer #f #f 32 (0 4294967295))))))
  (module "Accumulator" (exports "Accumulator")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "sum" (integer #f #f 32 (0 4294967295))) (sequence (assign (id sum) 0) (ghost-var-decl "total" (integer #f #f () ())) (ghost-assign (id total) 0) (do
          (chp-block (sequence (var-decl "x" (integer #f #f 16 (0 65535))) (sequence (recv (id L) (id x)) (ghost-assign (id total) (+ (id total) (id x))) (assign (id sum) (+ (id sum) (id x))) (eval (apply (id assert) (== (id sum) (id total)))) (send (id R) (id sum))))))))))))))
