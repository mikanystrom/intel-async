(cast3-file
  (interface "ReplSelNondet"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "ReplSelNondet" (exports "ReplSelNondet")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id result) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id result) 0) (repl-nondet-if "i" (range 0 (- 4 1))
                ((== (id x) (id i))
                  (assign (id result) (* (id i) 10)))) (send (id R) (id result)))))))))
