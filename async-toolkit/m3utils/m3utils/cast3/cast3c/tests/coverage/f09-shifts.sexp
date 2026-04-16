(cast3-file
  (interface "F09Shifts"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "F09Shifts" (exports "F09Shifts")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 16))) (assign (ident "x") (int-lit 1)) (assign (ident "x") (lshift (ident "x") (int-lit 4))) (assign (ident "x") (bit-or (ident "x") (int-lit 160))) (assign (ident "x") (rshift (ident "x") (int-lit 2))) (send (ident "R") (ident "x"))))))))
