(cast3-file
  (interface "ValExpr"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ValExpr" (exports "ValExpr")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "c" (named-type "color")) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "c") (val (bit-and (ident "x") (int-lit 3)) (named-type "color"))) (send (ident "R") (ord (ident "c")))))))))))
