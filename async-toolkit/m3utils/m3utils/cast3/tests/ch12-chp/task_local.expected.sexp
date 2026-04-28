(cast3-file
  (interface "TaskLocal"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "TaskLocal" (exports "TaskLocal")
    (reveal (ident "T") (process
      (chp
        (chp-task-def "relay" (formals (formal "x" - (bits-type (int-lit 8)))) (void-type) (send (ident "R") (ident "x")))
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (call "relay" (ident "x"))))))))))
