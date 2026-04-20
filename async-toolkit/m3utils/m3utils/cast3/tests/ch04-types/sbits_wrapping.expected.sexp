(cast3-file
  (interface "SbitsWrapping"
    (type-opaque "T" (process-type
        (port "R" + (sbits-type (int-lit 8))))))
  (module "SbitsWrapping" (exports "SbitsWrapping")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "s" (sbits-type (int-lit 8))) (seq (assign (ident "s") (int-lit 200)) (send (ident "R") (ident "s"))))))))))
