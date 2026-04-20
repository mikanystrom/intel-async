(cast3-file
  (interface "ProcLocal"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ProcLocal" (exports "ProcLocal")
    (func-def "double"
      (formals (formal "x" - (bits-type (int-lit 8))))
      (bits-type (int-lit 8))
      (assign (ident "double") (add (ident "x") (ident "x"))))
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "double" (ident "x")))))))))))
