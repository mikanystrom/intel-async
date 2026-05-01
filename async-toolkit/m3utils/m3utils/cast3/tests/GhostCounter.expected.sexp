(cast3-file
  (interface "GhostCounter"
    (type-opaque "T" (process-type
        (port "Inc" - (boolean #f))
        (port "Count" + (integer #f #f 8 (0 255))))))
  (module "GhostCounter" (exports "GhostCounter")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "n" (integer #f #f 8 (0 255))) (seq (assign (id n) 0) (ghost-var-decl "total" (integer #f #f () ())) (chp-block (seq (ghost-assign (id total) 0) (loop
          (chp-block (seq (var-decl "cmd" (boolean #f)) (seq (recv (id Inc) (id cmd)) (sel
                (guard (== (id cmd) #t)
                  (seq (ghost-assign (id total) (+ (id total) 1)) (assign (id n) (+ (id n) 1)) (assert (== (id n) (id total)))))
                (guard (== (id cmd) #f)
                  (skip))) (send (id Count) (id n))))))))))))))))
