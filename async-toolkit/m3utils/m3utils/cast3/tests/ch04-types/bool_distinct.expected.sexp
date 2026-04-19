(cast3-file
  (interface "BoolDistinct"
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "BoolDistinct" (exports "BoolDistinct")
    (reveal "T" (process
      (chp
        (seq (var-decl "flag" (bool-type)) (assign (ident "flag") (bool-lit #t)) (var-decl "n" (nat-sugar-type (int-lit 8))) (assign (ident "n") (b2i (ident "flag"))) (assign (ident "flag") (i2b (ident "n"))) (send (ident "R") (ident "flag"))))))))
