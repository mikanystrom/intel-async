(cast3-file
  (interface "AssertOneArg"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssertOneArg" (exports "AssertOneArg")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (chp-block (loop
          (seq (recv (ident "L") (ident "x")) (assert (lt (ident "x") (int-lit 200))) (send (ident "R") (ident "x")))))))))))
