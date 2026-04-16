(cast3-file
  (interface "F20ProcMinus"
    (func-forward "incr"
      (formals (formal "x" - (bits-type (int-lit 8))))
      (bits-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F20ProcMinus" (exports "F20ProcMinus")
    (func-def "incr"
      (formals (formal "x" - (bits-type (int-lit 8))))
      (bits-type (int-lit 8))
      (assign (ident "incr") (add (ident "x") (int-lit 1))))
    (reveal "T" (process
      (chp
        (seq (var-decl "r" (bits-type (int-lit 8))) (assign (ident "r") (call "incr" (int-lit 65))) (send (ident "R") (ident "r"))))))))
