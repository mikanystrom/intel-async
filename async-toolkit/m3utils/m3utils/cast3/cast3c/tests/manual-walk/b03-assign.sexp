(cast3-file
  (interface "B03Assign"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B03Assign" (exports "B03Assign")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (assign (ident "x") (int-lit 42)) (send (ident "R") (ident "x"))))))))
