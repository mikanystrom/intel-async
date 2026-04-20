(cast3-file
  (interface "ClosureForwardRef"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ClosureForwardRef" (exports "ClosureForwardRef")
    (const-def "MASK" (int-lit 255))
    (func-def "get_mask"
      (formals )
      (nat-unbounded)
      (assign (ident "get_mask") (ident "MASK")))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "v")) (send (ident "R") (bit-and (ident "v") (call "get_mask"))))))))))))
