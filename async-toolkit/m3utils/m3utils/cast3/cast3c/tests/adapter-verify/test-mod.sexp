(cast3-file
  (interface "TestMod"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "TestMod" (exports "TestMod")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 17)) (assign (ident "x") (floored-mod (ident "x") (int-lit 5))) (send (ident "R") (ident "x"))))))))
