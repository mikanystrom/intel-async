(cast3-file
  (interface "OpComparison"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (bool-type)))))
  (module "OpComparison" (exports "OpComparison")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (eq (ident "x") (int-lit 0))) (send (ident "R") (ne (ident "x") (int-lit 0))) (send (ident "R") (lt (ident "x") (int-lit 128))) (send (ident "R") (gt (ident "x") (int-lit 0))) (send (ident "R") (le (ident "x") (int-lit 255))) (send (ident "R") (ge (ident "x") (int-lit 0)))))))))))
