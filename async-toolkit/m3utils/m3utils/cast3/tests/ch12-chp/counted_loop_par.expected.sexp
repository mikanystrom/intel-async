(cast3-file
  (interface "CountedLoopPar"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "CountedLoopPar" (exports "CountedLoopPar")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 8)))) (seq (elab-par-loop "i" (range (int-lit 0) (sub (int-lit 4) (int-lit 1))) (assign (array-access (ident "a") (ident "i")) (int-lit 0))) (send (ident "R") (array-access (ident "a") (int-lit 0)))))))))))
