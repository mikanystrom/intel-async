(cast3-file
  (interface "SaturatingAdder"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "S" + (integer #f #f 8 (0 255)))))
    (assume "A_valid" "values on A are in [0..200]")
    (assume "B_valid" "values on B are in [0..55]")
    (guarantee "no_overflow" "values on S are in [0..255]")
    (guarantee "correct" "S = min(A + B, 255)"))
  (module "SaturatingAdder" (exports "SaturatingAdder")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (var-decl "sum" (integer #f #t () ())) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id sum) (+ (id a) (id b))) (nondet-if
                (guard (<= (id sum) 255)
                  (send (id S) (id sum)))
                (guard (> (id sum) 255)
                  (send (id S) 255))))))))))))
