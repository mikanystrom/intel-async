(cast3-file
  (interface "F22ProcInOut"
    (func-forward "bump"
      (formals (formal "x" +- (bits-type (int-lit 8))))
      (void-type))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F22ProcInOut" (exports "F22ProcInOut")
    (func-def "bump"
      (formals (formal "x" +- (bits-type (int-lit 8))))
      (void-type)
      (assign (ident "x") (add (ident "x") (int-lit 1))))
    (reveal "T" (process
      (chp
        (seq (var-decl "v" (bits-type (int-lit 8))) (assign (ident "v") (int-lit 16)) (call "bump" (ident "v")) (send (ident "R") (ident "v"))))))))
