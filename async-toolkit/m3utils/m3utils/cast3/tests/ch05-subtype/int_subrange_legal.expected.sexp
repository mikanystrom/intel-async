(cast3-file
  (interface "IntSubrangeLegal"
    (type-def small (integer #f #t () ((- 10) 10)))
    (type-def large (integer #f #t () ((- 128) 127)))
    (type-opaque T (process-type
        (port R + (id large)))))
  (module "IntSubrangeLegal" (exports "IntSubrangeLegal")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (id small) none)) (var1 (decl1 (id l) (id large) none)) (sequence (assign (id s) (- 5)) (assign (id l) (id s)) (send (id R) (id l)))))))))
