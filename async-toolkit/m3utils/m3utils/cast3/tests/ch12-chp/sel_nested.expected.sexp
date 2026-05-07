(cast3-file
  (interface "SelNested"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "SelNested" (exports "SelNested")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (if
                (#t
                  (if
                (#t
                  (send (id R) 2))
                (else
                  (send (id R) 1))))
                (else
                  (send (id R) 0))))))))))
