(cast3-file
  (interface "BitRangeField"
    (type-def "word" (record-type
        (field "hi" (bits-type (int-lit 16)))
        (field "lo" (bits-type (int-lit 16)))))
    (type-opaque "T" (process-type
        (port "L" - (ident "word"))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitRangeField" (exports "BitRangeField")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "w" (ident "word")) (loop
          (seq (recv (ident "L") (ident "w")) (send (ident "R") (bit-range (field-access (ident "w") "lo") (int-lit 7) (int-lit 0))))))))))))
