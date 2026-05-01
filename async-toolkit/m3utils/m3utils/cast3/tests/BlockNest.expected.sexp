(cast3-file
  (interface "BlockNest"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "BlockNest" (exports "BlockNest")
    (reveal (id T) (process
      (chp
        (chp-proc-def "inc" (formals (formal "v" - (integer #f #f 8 ()))) (integer #f #f 8 ()) (assign (id inc) (+ (id v) 1)))
        (chp-proc-def "dbl" (formals (formal "v" - (integer #f #f 8 ()))) (integer #f #f 8 ()) (assign (id dbl) (+ (id v) (id v))))
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (do
          (sequence (recv (id L) (id x)) (nondet-if
                (guard (< (id x) 128)
                  (chp-block (sequence (var-decl "tmp" (integer #f #f 8 ())) (sequence (assign (id tmp) (apply (id dbl) (id x))) (send (id R) (id tmp))))))
                (guard (>= (id x) 128)
                  (send (id R) (apply (id inc) (id x))))))))))))))
