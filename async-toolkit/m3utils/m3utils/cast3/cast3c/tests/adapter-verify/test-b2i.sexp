(cast3-file
  (interface "TestB2I"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "TestB2I" (exports "TestB2I")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (assign (ident "x") (call "b2i" (bool-lit #t))) (send (ident "R") (ident "x")) (assign (ident "x") (call "b2i" (bool-lit #f))) (send (ident "R") (ident "x"))))))))
