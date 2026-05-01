(cast3-file
  (interface "DiscardAssign"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "DiscardAssign" (exports "DiscardAssign")
    (reveal (id T) (process
      (chp
        (chp-proc-def "double" (formals (formal "x" - (integer #f #f 8 ()))) (integer #f #f 8 ()) (assign (id double) (+ (id x) (id x))))
        (chp-proc-def "greet" (formals ) (void-type) (eval (apply (id print) 42)))
        (chp-block (sequence (var-decl "y" (integer #f #f 8 ())) (sequence (assign (id y) (apply (id double) 5)) (assign (id y) (apply (id double) 5)) (apply (id greet)) (send (id R) (id y))))))))))
