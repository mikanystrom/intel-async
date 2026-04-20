(cast3-file
  (interface "BitRangeField"
    (type-def "word" (record-type
        (field "hi" (bits-type (int-lit 16)))
        (field "lo" (bits-type (int-lit 16)))))
    (type-opaque "T" (process-type
        (port "L" - (named-type "word"))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitRangeField" (exports "BitRangeField")
    (reveal (ident "T") (process
      (chp
        (seq (var-decl "w" (named-type "word")) (chp-block (loop
          (seq (recv (ident "L") (ident "w")) (send (ident "R") (bit-range (field-access (ident "w") "lo") (int-lit 7) (int-lit 0))))))))))))
