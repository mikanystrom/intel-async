(cast3-file
  (interface "SynthParSimple"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port B - (integer #f #f 8 ()))
        (port SumOut + (integer #f #f 8 ()))
        (port DiffOut + (integer #f #f 8 ())))))
  (module "SynthParSimple" (exports "SynthParSimple")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (var1 (decl1 (id sum) (integer #f #f 8 ()) none)) (var1 (decl1 (id diff) (integer #f #f 8 ()) none)) (do
          (#t (sequence (recv (id A) (id a)) (recv (id B) (id b)) (parallel (assign (id sum) (+ (id a) (id b))) (assign (id diff) (- (id a) (id b)))) (send (id SumOut) (id sum)) (send (id DiffOut) (id diff)))))))))))
