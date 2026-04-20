(cast3-file
  (interface "AssertTwoArg"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssertTwoArg" (exports "AssertTwoArg")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assert (lt (ident "x") (int-lit 100)) (string-lit "overflow")) (send (ident "R") (ident "x"))))))))))
