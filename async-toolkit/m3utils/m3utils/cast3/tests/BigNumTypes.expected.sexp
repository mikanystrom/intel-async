(cast3-file
  (interface "BigNumTypes"
    (const-def "SMALL" (int-lit 0))
    (const-def "ONE" (int-lit 1))
    (const-def "BYTE" (int-lit 255))
    (const-def "WORD32" (sub (exp (int-lit 2) (int-lit 32)) (int-lit 1)))
    (const-def "MAX63" (sub (exp (int-lit 2) (int-lit 63)) (int-lit 1)))
    (const-def "MAX64" (sub (exp (int-lit 2) (int-lit 64)) (int-lit 1)))
    (const-def "OVER64" (exp (int-lit 2) (int-lit 64)))
    (const-def "MAX128" (sub (exp (int-lit 2) (int-lit 128)) (int-lit 1)))
    (const-def "MAX256" (sub (exp (int-lit 2) (int-lit 256)) (int-lit 1)))
    (const-def "HUGE" (exp (int-lit 2) (int-lit 512)))
    (type-def "tiny0" (nat-type (int-lit 0) (int-lit 0)))
    (type-def "tiny1" (nat-type (int-lit 0) (int-lit 1)))
    (type-def "bit1" (bits-type (int-lit 1)))
    (type-def "w63" (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 63)) (int-lit 1))))
    (type-def "w64" (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 64)) (int-lit 1))))
    (type-def "over64" (nat-type (int-lit 0) (exp (int-lit 2) (int-lit 64))))
    (type-def "w65" (bits-type (int-lit 65)))
    (type-def "w128" (bits-type (int-lit 128)))
    (type-def "w256" (bits-type (int-lit 256)))
    (type-opaque "T" (process-type
        (port "A" - (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 128)) (int-lit 1))))
        (port "B" + (bits-type (int-lit 256))))))
  (module "BigNumTypes" (exports "BigNumTypes")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-type (int-lit 0) (sub (exp (int-lit 2) (int-lit 128)) (int-lit 1)))) (var-decl "y" (bits-type (int-lit 256))) (loop
          (seq (recv (ident "A") (ident "x")) (assign (ident "y") (int-lit 0)) (send (ident "B") (ident "y")))))))))))
