(cast3-file
  (interface "WaitShorthand"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "WaitShorthand" (exports "WaitShorthand")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (nondet-if
                ((probe (id R))
                  skip)) (send (id R) (id x)))))))))
