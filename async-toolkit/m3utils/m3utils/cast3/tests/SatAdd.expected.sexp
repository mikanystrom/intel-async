(cast3-file
  (interface "SatAdd"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port S + (integer #f #f 8 (0 255)))))
    (assume inputs_bounded "A + B never exceeds 510")
    (guarantee output_valid "S = min(A + B, 255)"))
  (module "SatAdd" (exports "SatAdd")
    (reveal (id T) (process
      (chp
        (do
          (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id sum) (integer #f #t () ()) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id sum) (+ (id a) (id b))) (nondet-if
                (guard (<= (id sum) 255)
                  (send (id S) (id sum)))
                (guard (> (id sum) 255)
                  (send (id S) 255)))))))))))
