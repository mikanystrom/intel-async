(cast3-file
  (interface "TernaryWorkaround"
    (func-def "max"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ())
      (nondet-if
                (guard (>= (id a) (id b))
                  (assign (id max) (id a)))
                (guard (< (id a) (id b))
                  (assign (id max) (id b)))))
    (func-def "min"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ())
      (nondet-if
                (guard (<= (id a) (id b))
                  (assign (id min) (id a)))
                (guard (> (id a) (id b))
                  (assign (id min) (id b)))))
    (func-def "clamp"
      (formals (formal "x" - (integer #f #f () ())) (formal "lo" - (integer #f #f () ())) (formal "hi" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id clamp) (apply (id min) (apply (id max) (id x) (id lo)) (id hi))))
    (const-def "CLAMPED" (apply (id clamp) 500 0 255))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "TernaryWorkaround" (exports "TernaryWorkaround")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id L) (id x)) (send (id R) (apply (id clamp) (id x) 10 200)))))))))))
