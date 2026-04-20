(cast3-file
  (interface "BoolLiterals"
    (type-opaque "T" (process-type
        (port "L" - (bool-type))
        (port "R" + (bool-type)))))
  (module "BoolLiterals" (exports "BoolLiterals")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (seq (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (send (ident "R") (ident "a"))))))))))
