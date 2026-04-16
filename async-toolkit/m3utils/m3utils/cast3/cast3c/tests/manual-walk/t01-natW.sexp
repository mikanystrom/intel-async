(cast3-file
  (interface "T01NatW"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8))))))
  (module "T01NatW" (exports "T01NatW")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x"))))))))
