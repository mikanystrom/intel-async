(cast3-file
  (interface "SimpleIf"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "SimpleIf" (exports "SimpleIf")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (if
                (#t
                  (assign (id x) 10))
                ((not #t)
                  (assign (id x) 1))
          (else skip)) (send (id R) (id x)))))))))
