(cast3-file
  (interface "RecordEnd"
    (type-def "point" (record-type
        (field "x" (nat-sugar-type (int-lit 16)))
        (field "y" (nat-sugar-type (int-lit 16)))))
    (type-def "color" (record-type
        (field "r" (nat-sugar-type (int-lit 8)))
        (field "g" (nat-sugar-type (int-lit 8)))
        (field "b" (nat-sugar-type (int-lit 8)))))
    (type-def "pixel" (record-type
        (field "pos" (ident "point"))
        (field "col" (ident "color"))
        (field "alpha" (nat-sugar-type (int-lit 8)))))
    (type-opaque "T" (process-type
        (port "In" - (ident "pixel"))
        (port "Out" + (ident "pixel")))))
  (module "RecordEnd" (exports "RecordEnd")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "p" (ident "pixel")) (loop
          (seq (recv (ident "In") (ident "p")) (send (ident "Out") (ident "p")))))))))))
