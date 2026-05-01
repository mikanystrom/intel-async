(cast3-file
  (generic-interface "Buf" (params (param-nat "W"))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id W) ()))
        (port "R" + (integer #f #f (id W) ())))))
  (module "Buf" (exports "Buf")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f (id W) ())) (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
  (interface "Top"
    (type-opaque "T" (process-type)))
  (module "Top" (exports "Top")
    (reveal (id T) (process
      (subcells
        (chan-decl "c" (slack 1))
        (chan-decl "d" (slack 1))
        (instance "b" (instantiated-type (inst-type (id Buf) (actuals 8) "T") (actuals (id c) (id d)))))))))
