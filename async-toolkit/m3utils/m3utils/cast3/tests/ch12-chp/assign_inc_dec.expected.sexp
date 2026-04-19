(cast3-file
  (interface "AssignIncDec"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignIncDec" (exports "AssignIncDec")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (post-inc (ident "x")) (post-dec (ident "x")) (send (ident "R") (ident "x"))))))))))
