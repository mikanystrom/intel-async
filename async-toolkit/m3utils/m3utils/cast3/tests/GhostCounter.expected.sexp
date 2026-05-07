(cast3-file
  (interface "GhostCounter"
    (type-opaque T (process-type
        (port Inc - (boolean #f))
        (port Count + (integer #f #f 8 (0 255))))))
  (module "GhostCounter" (exports "GhostCounter")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (sequence (assign (id n) 0) (ghost-var-decl "total" (integer #f #f () ())) (sequence (ghost-assign (id total) 0) (do
          (sequence (var1 (decl1 (id cmd) (boolean #f) none)) (sequence (recv (id Inc) (id cmd)) (nondet-if
                (guard (== (id cmd) #t)
                  (sequence (ghost-assign (id total) (+ (id total) 1)) (assign (id n) (+ (id n) 1)) (eval (apply (id assert) (== (id n) (id total))))))
                (guard (== (id cmd) #f)
                  skip)) (send (id Count) (id n)))))))))))))
