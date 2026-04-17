(cast3-file
  (interface "TestDiv"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "TestDiv" (exports "TestDiv")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 17)) (assign (ident "x") (floored-div (ident "x") (int-lit 5))) (send (ident "R") (ident "x"))))))))
