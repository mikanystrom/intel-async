(cast3-file
  (interface "MultiPar"
    (type-opaque "T" (process-type
        (port "A" - (bits-type (int-lit 8)))
        (port "B" - (bits-type (int-lit 8)))
        (port "C" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "MultiPar" (exports "MultiPar")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (var-decl "b" (bits-type (int-lit 8))) (var-decl "c" (bits-type (int-lit 8))) (seq (par (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (recv (ident "C") (ident "c"))) (send (ident "R") (add (add (ident "a") (ident "b")) (ident "c")))))))))))
