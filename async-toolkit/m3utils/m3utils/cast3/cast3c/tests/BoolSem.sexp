(cast3-file
  (interface "BoolSem"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BoolSem" (exports "BoolSem")
    (reveal "T" (process
      (chp
        (seq (var-decl "b" (bool-type)) (var-decl "x" (bits-type (int-lit 8))) (assign (ident "b") (bool-lit #t)) (assign (ident "x") (bit-and (ident "b") (int-lit 255))) (send (ident "R") (ident "x"))))))))
