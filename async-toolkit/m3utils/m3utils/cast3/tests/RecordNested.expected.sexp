(cast3-file
  (interface "RecordNested"
    (type-def "point" (record-type
        (field "x" (nat-sugar-type (int-lit 16)))
        (field "y" (nat-sugar-type (int-lit 16)))))
    (type-def "rect" (record-type
        (field "origin" (ident "point"))
        (field "width" (nat-sugar-type (int-lit 16)))
        (field "height" (nat-sugar-type (int-lit 16)))))
    (type-opaque "T" (process-type
        (port "R" - (ident "rect"))
        (port "Area" + (nat-sugar-type (int-lit 32))))))
  (module "RecordNested" (exports "RecordNested")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "r" (ident "rect")) (var-decl "a" (nat-sugar-type (int-lit 32))) (loop
          (seq (recv (ident "R") (ident "r")) (assign (ident "a") (mul (field-access (ident "r") "width") (field-access (ident "r") "height"))) (send (ident "Area") (ident "a")))))))))))
