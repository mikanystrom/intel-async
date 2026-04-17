(cast3-file
  (interface "TestPeek"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "TestPeek" (exports "TestPeek")
    (reveal "T" (process
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (assign (ident "x") (peek (ident "L"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
