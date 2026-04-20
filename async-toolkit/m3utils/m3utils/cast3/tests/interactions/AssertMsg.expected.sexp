(cast3-file
  (interface "AssertMsg"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "AssertMsg" (exports "AssertMsg")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (loop
          (seq (recv (ident "L") (ident "x")) (assert (lt (ident "x") (int-lit 100)) (string-lit "input too large")) (send (ident "R") (ident "x")))))))))))
