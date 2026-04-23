(cast3-file
  (interface "ArrayFixed"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 32))))))
  (module "ArrayFixed" (exports "ArrayFixed")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "mem" (array-type (subrange-type (int-lit 0) (int-lit 1023)) (bits-type (int-lit 32)))) (seq (assign (array-access (ident "mem") (int-lit 0)) (hex-lit 3735928559)) (send (ident "R") (array-access (ident "mem") (int-lit 0)))))))))))
