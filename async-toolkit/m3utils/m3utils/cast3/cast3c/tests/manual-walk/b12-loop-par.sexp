(cast3-file
  (generic-interface "B12LoopPar" (params (param-nat "N"))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (generic-module "B12LoopPar" (params (param-nat "N")) (exports "B12LoopPar")
    (reveal "T" (process
      (chp
        (elab-par-loop "i" (range (int-lit 0) (sub (ident "N") (int-lit 1))) (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))
