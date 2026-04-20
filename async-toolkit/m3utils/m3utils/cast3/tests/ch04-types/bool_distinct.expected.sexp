(cast3-file
  (interface "BoolDistinct"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "BoolDistinct" (exports "BoolDistinct")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "flag" (bool-type)) (var-decl "n" (nat-sugar-type (int-lit 8))) (seq (assign (ident "flag") (bool-lit #t)) (assign (ident "n") (call "b2i" (ident "flag"))) (assign (ident "flag") (call "i2b" (ident "n"))) (send (ident "R") (ident "flag"))))))))))
