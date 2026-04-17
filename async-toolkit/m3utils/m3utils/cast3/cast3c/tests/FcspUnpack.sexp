(cast3-file
  (interface "FcspUnpack"
    (type-def "s_type" (record-type
        (field "a" (bits-type (int-lit 8)))
        (field "b" (bits-type (int-lit 8)))
        (field "c" (bits-type (int-lit 8)))
        (field "d" (bits-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 32))))))
  (module "FcspUnpack" (exports "FcspUnpack")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (named-type "s_type")) (var-decl "y" (bits-type (int-lit 32))) (assign (field-access (ident "x") "a") (int-lit 2)) (assign (field-access (ident "x") "b") (int-lit 0)) (assign (field-access (ident "x") "c") (int-lit 0)) (assign (field-access (ident "x") "d") (int-lit 0)) (assign (ident "y") (pack (ident "x"))) (print (ident "y")) (send (ident "R") (ident "y")) (assign (ident "y") (int-lit 3236805310)) (assign (ident "x") (unpack (ident "y"))) (assign (ident "y") (pack (ident "x"))) (print (ident "y")) (send (ident "R") (ident "y"))))))))
