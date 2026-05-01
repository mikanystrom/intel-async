(cast3-file
  (interface "AbortTest"
    (type-opaque "T" (process-type
        (port "Cmd" - (integer #f #f 2 (0 3)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "AbortTest" (exports "AbortTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "cmd" (integer #f #f 2 (0 3))) (do
          (sequence (recv (id Cmd) (id cmd)) (nondet-if
                (guard (== (id cmd) 0)
                  (send (id R) 0))
                (guard (== (id cmd) 1)
                  (send (id R) 1))
                (guard (== (id cmd) 2)
                  (send (id R) 2))
                (guard (== (id cmd) 3)
                  (eval (apply (id abort))))))))))))))
