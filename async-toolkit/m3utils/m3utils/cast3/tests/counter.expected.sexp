(cast3-file
  (interface "Counter"
    (type-opaque "T" (process-type
        (port "Count" + (integer #f #f 7 (0 99))))))
  (module "Counter" (exports "Counter")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "n" (integer #f #f 7 (0 99))) (seq (assign (id n) 0) (loop
          (seq (send (id Count) (id n)) (sel
                (guard (< (id n) 99)
                  (assign (id n) (+ (id n) 1)))
                (guard (== (id n) 99)
                  (assign (id n) 0)))))))))))))
