(cast3-file
  (interface "SeqComp"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "SeqComp" (exports "SeqComp")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "y" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "y") (ident "x")) (post-inc (ident "y")) (send (ident "R") (ident "y"))))))))))
