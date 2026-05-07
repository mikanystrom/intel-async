(cast3-file
  (interface "SelNondet"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "SelNondet" (exports "SelNondet")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (nondet-if
                (#t
                  (send (id R) 1))
                ((not #t)
                  (send (id R) 2))
                (else
                  (send (id R) 0))))))))))
