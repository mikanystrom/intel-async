(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Count" + (integer #f #f 7 (0 99))))))
  (module "Counter" (exports "Counter")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "n" (integer #f #f 7 (0 99))) (sequence (assign (id n) 0) (do
          (sequence (send (id Count) (id n)) (nondet-if
                (guard (< (id n) 99)
                  (assign (id n) (+ (id n) 1)))
                (guard (== (id n) 99)
                  (assign (id n) 0)))))))))))))
