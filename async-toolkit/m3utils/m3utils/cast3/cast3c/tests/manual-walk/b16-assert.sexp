(cast3-file
  (interface "B16Assert"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B16Assert" (exports "B16Assert")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (assert (eq (ident "x") (ident "x"))) (send (ident "R") (ident "x"))))))))
