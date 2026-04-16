(cast3-file
  (interface "PeekExprTest"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PeekExprTest" (exports "PeekExprTest")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (loop
          (seq (assign (ident "x") (peek-expr (ident "L"))) (recv (ident "L") (ident "x")) (send (ident "R") (ident "x"))))))))))
