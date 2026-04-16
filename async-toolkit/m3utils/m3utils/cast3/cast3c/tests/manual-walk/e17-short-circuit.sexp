(cast3-file
  (interface "E17ShortCircuit"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "E17ShortCircuit" (exports "E17ShortCircuit")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (send (ident "R") (&& (ident "a") (ident "b"))) (send (ident "R") (|| (ident "a") (ident "b")))))))))
