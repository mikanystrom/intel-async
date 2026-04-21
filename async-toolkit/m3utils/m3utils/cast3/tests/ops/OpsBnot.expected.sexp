(cast3-file
  (interface "OpsBnot"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "OpsBnot" (exports "OpsBnot")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "c" (bits-type (int-lit 16))) (seq (assign (ident "a") (int-lit 255)) (assign (ident "c") (bit-not (ident "a"))) (assign (ident "c") (bit-not (int-lit 0))) (assign (ident "c") (bit-not (bit-not (ident "a")))) (send (ident "R") (ident "c"))))))))))
