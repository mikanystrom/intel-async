(cast3-file
  (interface "PeekExpr"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PeekExpr" (exports "PeekExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (assign (ident "x") (peek (ident "L"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x")))))))))))
