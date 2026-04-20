(cast3-file
  (interface "AssertOneArg"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssertOneArg" (exports "AssertOneArg")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (assert (lt (ident "x") (int-lit 200))) (send (ident "R") (ident "x")))))))))))
