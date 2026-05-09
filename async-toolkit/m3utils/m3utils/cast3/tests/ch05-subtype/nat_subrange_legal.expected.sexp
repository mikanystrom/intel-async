(cast3-file
  (interface "NatSubrangeLegal"
    (type-def narrow (integer #f #f 7 (0 99)))
    (type-def wide (integer #f #f 8 (0 255)))
    (type-opaque T (process-type
        (port R + (id wide)))))
  (module "NatSubrangeLegal" (exports "NatSubrangeLegal")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (id narrow) none)) (var1 (decl1 (id w) (id wide) none)) (sequence (assign (id n) 50) (assign (id w) (id n)) (send (id R) (id w)))))))))
