(cast3-file
  (interface "LoopNondetGuard"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 ()))
        (port "B" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "LoopNondetGuard" (exports "LoopNondetGuard")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (do
                ((!= (id a) (id b))
                  (if
                ((> (id a) (id b))
                  (assign (id a) (- (id a) (id b))))
                ((> (id b) (id a))
                  (assign (id b) (- (id b) (id a))))))) (send (id R) (id a)))))))))
