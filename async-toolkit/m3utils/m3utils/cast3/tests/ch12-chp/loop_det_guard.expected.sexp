(cast3-file
  (interface "LoopDetGuard"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "LoopDetGuard" (exports "LoopDetGuard")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id done) (boolean #f) none)) (sequence (assign (id done) #f) (do
                ((not (id done))
                  (sequence (recv (id L) (id x)) (if
                (#t
                  (assign (id done) #t))
                (else
                  (send (id R) (id x))))))))))))))
