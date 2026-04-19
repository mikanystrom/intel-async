(cast3-file
  (interface "E2eAdder"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "S" + (bits-type (int-lit 8))))))
  (module "E2eAdder" (exports "E2eAdder")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (chp-block (loop
          (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "S") (add (ident "a") (ident "b"))))))))))))
