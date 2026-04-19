(cast3-file
  (interface "ParComp"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ParComp" (exports "ParComp")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (chp-block (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "R") (add (ident "a") (ident "b")))))))))))
