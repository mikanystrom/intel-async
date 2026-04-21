(cast3-file
  (interface "BlockNested"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BlockNested" (exports "BlockNested")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (chp-block (seq (var-decl "a" (bits-type (int-lit 8))) (seq (assign (ident "a") (ident "x")) (chp-block (seq (var-decl "b" (bits-type (int-lit 8))) (seq (assign (ident "b") (ident "a")) (post-inc (ident "b")) (send (ident "R") (ident "b"))))))))))))))))
