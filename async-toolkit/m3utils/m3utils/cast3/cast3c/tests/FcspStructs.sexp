(cast3-file
  (interface "FcspStructs"
    (type-def "s_type" (record-type
        (field "a" (bits-type (int-lit 4)))
        (field "c" (bits-type (int-lit 4)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspStructs" (exports "FcspStructs")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (named-type "s_type")) (var-decl "y" (nat-sugar-type (int-lit 32))) (assign (field-access (ident "x") "c") (int-lit 7)) (assign (ident "y") (mul (int-lit 2) (field-access (ident "x") "c"))) (print (ident "y")) (send (ident "R") (ident "y"))))))))
