(cast3-file
  (interface "SeqComp"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SeqComp" (exports "SeqComp")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "y") (add (ident "x") (int-lit 1))) (send (ident "R") (ident "y"))))))))))
