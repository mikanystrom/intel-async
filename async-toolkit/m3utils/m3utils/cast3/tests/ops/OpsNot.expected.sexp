(cast3-file
  (interface "OpsNot"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsNot" (exports "OpsNot")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "r" (bool-type)) (seq (assign (ident "a") (bool-lit #t)) (assign (ident "r") (bit-not (ident "a"))) (assign (ident "r") (bit-not (bit-not (ident "a")))) (assign (ident "r") (bit-not (bool-lit #t))) (assign (ident "r") (bit-not (bool-lit #f))) (send (ident "R") (ident "r"))))))))))
