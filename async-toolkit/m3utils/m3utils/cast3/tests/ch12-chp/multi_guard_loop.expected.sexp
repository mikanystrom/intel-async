(cast3-file
  (interface "MultiGuardLoop"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "MultiGuardLoop" (exports "MultiGuardLoop")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id a)) (recv (id L) (id b)) (do
                ((> (id a) 0)
                  (post-dec (id a)))
                ((> (id b) 0)
                  (post-dec (id b)))) (send (id R) (id a)) (send (id R) (id b)))))))))
