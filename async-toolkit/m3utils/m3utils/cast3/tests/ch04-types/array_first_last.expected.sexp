(cast3-file
  (interface "ArrayFirstLast"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ArrayFirstLast" (exports "ArrayFirstLast")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (array-type (int-lit 0) (int-lit 7) (nat-sugar-type (int-lit 8)))) (send (ident "R") (first (named-type "a"))) (send (ident "R") (last (named-type "a")))))))))
