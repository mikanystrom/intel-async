(cast3-file
  (interface "NondetSel"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "NondetSel" (exports "NondetSel")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (nondet-if
                (guard (> (id a) (id b))
                  (send (id R) (id a)))
                (guard (> (id b) (id a))
                  (send (id R) (id b)))
                (guard (== (id a) (id b))
                  (send (id R) (id a))))))))))))
