(cast3-file
  (interface "Doubler"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "Doubler" (exports "Doubler")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "In") (ident "x")) (send (ident "Out") (add (ident "x") (ident "x")))))))))
