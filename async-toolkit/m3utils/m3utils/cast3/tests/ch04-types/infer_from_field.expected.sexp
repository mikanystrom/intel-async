(cast3-file
  (interface "InferFromField"
    (type-def "point" (record-type
        (field "x" (nat-sugar-type (int-lit 8)))
        (field "y" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferFromField" (exports "InferFromField")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "r" (ident "point")) (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (assign (field-access (ident "r") "x") (int-lit 10)) (assign (ident "v") (field-access (ident "r") "x")) (send (ident "R") (ident "v"))))))))))
