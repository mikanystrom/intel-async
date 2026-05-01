(cast3-file
  (interface "SatAdd"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "S" + (integer #f #f 8 (0 255)))))
    (assume "inputs_bounded" "A + B never exceeds 510")
    (guarantee "output_valid" "S = min(A + B, 255)"))
  (module "SatAdd" (exports "SatAdd")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (var-decl "sum" (integer #f #t () ())) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id sum) (+ (id a) (id b))) (nondet-if
                (guard (<= (id sum) 255)
                  (send (id S) (id sum)))
                (guard (> (id sum) 255)
                  (send (id S) 255))))))))))))
