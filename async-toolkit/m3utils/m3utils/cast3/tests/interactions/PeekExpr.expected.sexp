(cast3-file
  (interface "PeekExpr"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "PeekExpr" (exports "PeekExpr")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "peeked" (nat-sugar-type (int-lit 8))) (var-decl "actual" (nat-sugar-type (int-lit 8))) (loop
          (seq (assign (ident "peeked") (peek (ident "L"))) (recv (ident "L") (ident "actual")) (send (ident "R") (ident "actual")))))))))))
