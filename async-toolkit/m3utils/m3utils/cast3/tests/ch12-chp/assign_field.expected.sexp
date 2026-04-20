(cast3-file
  (interface "AssignField"
    (type-def "h" (record-type
        (field "src" (nat-sugar-type (int-lit 8)))
        (field "dst" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignField" (exports "AssignField")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "r" (ident "h")) (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (field-access (ident "r") "dst") (int-lit 0)) (send (ident "R") (ident "x"))))))))))
