(cast3-file
  (interface "BlockInline"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BlockInline" (exports "BlockInline")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (chp-block (seq (var-decl "tmp" (bits-type (int-lit 8))) (seq (assign (ident "tmp") (ident "x")) (post-inc (ident "tmp")) (send (ident "R") (ident "tmp")))))))))))))
