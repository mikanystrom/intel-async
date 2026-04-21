(cast3-file
  (interface "AssignIncDec"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignIncDec" (exports "AssignIncDec")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (post-inc (ident "x")) (post-dec (ident "x")) (send (ident "R") (ident "x"))))))))))
