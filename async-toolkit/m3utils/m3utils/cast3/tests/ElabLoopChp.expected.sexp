(cast3-file
  (interface "ElabLoopChp"
    (const-def "N" (int-lit 4))
    (type-opaque "T" (process-type
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "ElabLoopChp" (exports "ElabLoopChp")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "buf" (array-type (subrange-type (int-lit 0) (int-lit 3)) (nat-sugar-type (int-lit 8)))) (seq (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (assign (array-access (ident "buf") (ident "i")) (ident "i"))) (elab-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (send (ident "Out") (array-access (ident "buf") (ident "i"))))))))))))
