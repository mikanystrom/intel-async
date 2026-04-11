(cast3-file
  (interface "OpsNot"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "OpsNot" (exports "OpsNot")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "r" (bool-type)) (assign (ident "a") (bool-lit true)) (assign (ident "r") (bit-not (ident "a"))) (assign (ident "r") (bit-not (bit-not (ident "a")))) (assign (ident "r") (bit-not (bool-lit true))) (assign (ident "r") (bit-not (bool-lit false))) (send (ident "R") (ident "r"))))))))
