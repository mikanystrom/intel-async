(cast3-file
  (interface "OpenArrayTest"
    (func-def "sum_array"
      (formals (formal "a" - (open-array-type (nat-sugar-type (int-lit 16)))) (formal "n" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 32))
      (chp-block (seq (var-decl-init "i" (nat-sugar-type (int-lit 8)) (int-lit 0)) (var-decl-init "s" (nat-sugar-type (int-lit 32)) (int-lit 0)) (assign (ident "sum_array") (ident "s")))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "OpenArrayTest" (exports "OpenArrayTest")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "fixed" (array-type (subrange-type (int-lit 0) (int-lit 3)) (nat-sugar-type (int-lit 16)))) (var-decl "total" (nat-sugar-type (int-lit 32))) (seq (assign (array-access (ident "fixed") (int-lit 0)) (int-lit 10)) (assign (array-access (ident "fixed") (int-lit 1)) (int-lit 20)) (assign (array-access (ident "fixed") (int-lit 2)) (int-lit 30)) (assign (array-access (ident "fixed") (int-lit 3)) (int-lit 40)) (assign (ident "total") (call "sum_array" (ident "fixed") (int-lit 4))) (send (ident "R") (ident "total"))))))))))
