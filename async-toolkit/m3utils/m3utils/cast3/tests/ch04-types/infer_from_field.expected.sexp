(cast3-file
  (interface "InferFromField"
    (type-def "point" (record-type
        (field "x" (nat-sugar-type (int-lit 8)))
        (field "y" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferFromField" (exports "InferFromField")
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (seq (var-decl "r" (named-type "point")) (var-decl "v" (nat-sugar-type (int-lit 8))) (chp-block (seq (assign (field-access (ident "r") "x") (int-lit 10)) (assign (ident "v") (field-access (ident "r") "x")) (send (ident "R") (ident "v"))))))))))
