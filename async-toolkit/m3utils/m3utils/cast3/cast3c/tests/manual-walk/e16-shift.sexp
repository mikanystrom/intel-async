(cast3-file
  (interface "E16Shift"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 32))))))
  (module "E16Shift" (exports "E16Shift")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 32))) (assign (ident "x") (int-lit 1)) (send (ident "R") (lshift (ident "x") (int-lit 4))) (send (ident "R") (rshift (ident "x") (int-lit 1)))))))))
