(cast3-file
  (interface "FieldAccess"
    (type-def "hdr" (record-type
        (field "a" (bits-type (int-lit 4)))
        (field "b" (bits-type (int-lit 4)))))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "FieldAccess" (exports "FieldAccess")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "h" (ident "hdr")) (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (field-access (ident "h") "a") (bit-range (ident "x") (int-lit 7) (int-lit 4))) (assign (field-access (ident "h") "b") (bit-range (ident "x") (int-lit 3) (int-lit 0))) (send (ident "R") (add (field-access (ident "h") "a") (field-access (ident "h") "b")))))))))))
