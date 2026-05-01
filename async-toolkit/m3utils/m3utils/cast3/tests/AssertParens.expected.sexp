(cast3-file
  (interface "AssertParens"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "AssertParens" (exports "AssertParens")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id L) (id x)) (eval (apply (id assert) (<= (id x) 255))) (eval (apply (id assert) (>= (id x) 0))) (eval (apply (id assert) (== (id x) (id x)))) (send (id R) (id x)))))))))))
