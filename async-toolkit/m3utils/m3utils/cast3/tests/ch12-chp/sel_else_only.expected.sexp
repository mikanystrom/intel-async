(cast3-file
  (interface "SelElseOnly"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "SelElseOnly" (exports "SelElseOnly")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (if
                (#t
                  (send (id R) 100))
                (else
                  (send (id R) (id x)))))))))))
