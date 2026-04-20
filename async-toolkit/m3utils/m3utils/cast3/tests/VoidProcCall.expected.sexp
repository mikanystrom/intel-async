(cast3-file
  (interface "VoidProcCall"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "VoidProcCall" (exports "VoidProcCall")
    (func-def "add_to"
      (formals (formal "v" - (bits-type (int-lit 8))) (formal "dst" - (bits-type (int-lit 8))))
      (bits-type (int-lit 8))
      (assign (ident "add_to") (add (ident "v") (ident "dst"))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "y") (int-lit 10)) (call "add_to" (ident "x") (ident "y")) (send (ident "R") (ident "y"))))))))))
