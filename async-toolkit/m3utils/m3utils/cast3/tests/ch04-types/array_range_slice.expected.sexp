(cast3-file
  (interface "ArraySlice"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 32))))))
  (module "ArraySlice" (exports "ArraySlice")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (array-type (subrange-type (int-lit 0) (int-lit 7)) (bits-type (int-lit 32)))) (var-decl "b" (array-type (subrange-type (int-lit 0) (int-lit 3)) (bits-type (int-lit 32)))) (assign (ident "b") (array-slice (ident "a") (int-lit 2) (int-lit 5))))))))))
