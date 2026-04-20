(cast3-file
  (interface "BoolBasic"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "BoolBasic" (exports "BoolBasic")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (seq (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (send (ident "R") (bit-and (ident "a") (ident "b"))) (send (ident "R") (bit-or (ident "a") (ident "b"))) (send (ident "R") (bit-xor (ident "a") (ident "b"))) (send (ident "R") (bit-not (ident "a")))))))))))
