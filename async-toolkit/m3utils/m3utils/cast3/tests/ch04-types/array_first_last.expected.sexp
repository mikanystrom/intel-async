(cast3-file
  (interface "ArrayFirstLast"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ArrayFirstLast" (exports "ArrayFirstLast")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 7)) (nat-sugar-type (int-lit 8)))) (seq (send (ident "R") (first (ident "a"))) (send (ident "R") (last (ident "a")))))))))))
