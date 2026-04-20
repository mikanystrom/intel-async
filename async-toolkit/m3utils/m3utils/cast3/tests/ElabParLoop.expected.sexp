(cast3-file
  (interface "ElabParLoop"
    (const-def "N" (int-lit 8))
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "ElabParLoop" (exports "ElabParLoop")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (elab-par-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (send (ident "Out") (add (ident "x") (ident "i"))))))))))))
