(cast3-file
  (interface "ParSeqBinding"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ParSeqBinding" (exports "ParSeqBinding")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "r" (bits-type (int-lit 8))) (seq (assign (ident "r") (int-lit 0)) (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b"))) (send (ident "R") (add (ident "a") (ident "b")))))))))))
