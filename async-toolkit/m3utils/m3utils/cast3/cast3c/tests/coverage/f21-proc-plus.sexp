(cast3-file
  (interface "F21ProcPlus"
    (func-forward "setv"
      (formals (formal "r" + (bits-type (int-lit 8))))
      (void-type))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F21ProcPlus" (exports "F21ProcPlus")
    (func-def "setv"
      (formals (formal "r" + (bits-type (int-lit 8))))
      (void-type)
      (assign (ident "r") (int-lit 90)))
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (call "setv" (ident "x")) (send (ident "R") (ident "x"))))))))
