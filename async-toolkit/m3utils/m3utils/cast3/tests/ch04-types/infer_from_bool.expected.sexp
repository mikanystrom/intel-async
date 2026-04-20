(cast3-file
  (interface "InferFromBool"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "InferFromBool" (exports "InferFromBool")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "x" (bool-type)) (seq (assign (ident "x") (bool-lit #t)) (det-sel
                (guard (eq (ident "x") (bool-lit #t))
                  (send (ident "R") (int-lit 1)))
                (else-guard
                  (send (ident "R") (int-lit 0))))))))))))
