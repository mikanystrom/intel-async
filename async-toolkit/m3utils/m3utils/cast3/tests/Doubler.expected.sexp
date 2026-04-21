(cast3-file
  (interface "Doubler"
    (type-opaque "T" (process-type
        (port "In" - (nat-sugar-type (int-lit 8)))
        (port "Out" + (nat-sugar-type (int-lit 8))))))
  (module "Doubler" (exports "Doubler")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "In") (ident "x")) (send (ident "Out") (add (ident "x") (ident "x")))))))))))
