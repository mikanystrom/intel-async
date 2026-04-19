(cast3-file
  (interface "AssertOneArg"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssertOneArg" (exports "AssertOneArg")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (chp-block (seq (recv (ident "L") (ident "x")) (assert (lt (ident "x") (int-lit 100))) (send (ident "R") (ident "x"))))))))))
