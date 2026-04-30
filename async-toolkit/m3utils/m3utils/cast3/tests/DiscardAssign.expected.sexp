(cast3-file
  (interface "DiscardAssign"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "DiscardAssign" (exports "DiscardAssign")
    (reveal (ident "T") (process
      (chp
        (chp-proc-def "double" (formals (formal "x" - (bits-type (int-lit 8)))) (bits-type (int-lit 8)) (assign (ident "double") (add (ident "x") (ident "x"))))
        (chp-proc-def "greet" (formals ) (void-type) (print (int-lit 42)))
        (chp-block (seq (var-decl "y" (bits-type (int-lit 8))) (seq (assign (ident "y") (call "double" (int-lit 5))) (assign (ident "y") (call "double" (int-lit 5))) (call "greet") (send (ident "R") (ident "y"))))))))))
