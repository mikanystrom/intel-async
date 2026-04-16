(cast3-file
  (interface "F14Par"
    (type-opaque "T" (process-type
        (port "A" + (bits-type (int-lit 8)))
        (port "B" + (bits-type (int-lit 8))))))
  (module "F14Par" (exports "F14Par")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (bits-type (int-lit 8))) (assign (ident "x") (int-lit 17)) (assign (ident "y") (int-lit 34)) (par (send (ident "A") (ident "x")) (send (ident "B") (ident "y")))))))))
