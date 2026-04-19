(cast3-file
  (interface "BlockNested"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BlockNested" (exports "BlockNested")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (var-decl "a" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "a") (ident "x")) (var-decl "b" (bits-type (int-lit 8))) (chp-block (seq (assign (ident "b") (add (ident "a") (int-lit 1))) (send (ident "R") (ident "b"))))))))))))))
