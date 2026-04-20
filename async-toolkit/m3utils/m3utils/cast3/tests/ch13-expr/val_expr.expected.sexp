(cast3-file
  (interface "ValExpr"
    (type-def "color" (enum-type "red" "green" "blue"))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "ValExpr" (exports "ValExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "c" (ident "color")) (seq (recv (ident "L") (ident "x")) (assign (ident "c") (val (bit-and (ident "x") (int-lit 3)) (ident "color"))) (send (ident "R") (call "ord" (ident "c")))))))))))
