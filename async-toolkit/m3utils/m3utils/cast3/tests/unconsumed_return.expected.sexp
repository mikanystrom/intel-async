(cast3-file
  (interface "UnconsumedReturn"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "UnconsumedReturn" (exports "UnconsumedReturn")
    (reveal (id T) (process
      (chp
        (chp-proc-def "double" (formals (formal "x" - (integer #f #f 8 ()))) (integer #f #f 8 ()) (assign (id double) (+ (id x) (id x))))
        (chp-block (sequence (apply (id double) 42) (send (id R) 0))))))))
