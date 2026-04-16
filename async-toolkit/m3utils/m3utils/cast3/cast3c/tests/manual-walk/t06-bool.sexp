(cast3-file
  (interface "T06Bool"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "T06Bool" (exports "T06Bool")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bool-type)) (assign (ident "x") (bool-lit #t)) (send (ident "R") (ident "x"))))))))
