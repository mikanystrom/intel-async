(cast3-file
  (interface "B17Print"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "B17Print" (exports "B17Print")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (print (ident "x"))))))))
