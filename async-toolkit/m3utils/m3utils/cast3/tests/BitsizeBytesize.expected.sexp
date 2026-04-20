(cast3-file
  (interface "BitsizeBytesize"
    (type-def "pixel" (record-type
        (field "r" (nat-sugar-type (int-lit 8)))
        (field "g" (nat-sugar-type (int-lit 8)))
        (field "b" (nat-sugar-type (int-lit 8)))
        (field "a" (nat-sugar-type (int-lit 8)))))
    (const-def "PIXEL_BITS" (bitsize (ident "pixel")))
    (const-def "PIXEL_BYTES" (bytesize (ident "pixel")))
    (type-def "nat8" (nat-sugar-type (int-lit 8)))
    (const-def "NAT8_BITS" (bitsize (ident "nat8")))
    (type-opaque "T" (process-type
        (port "L" - (ident "pixel"))
        (port "R" + (bits-type (ident "PIXEL_BITS"))))))
  (module "BitsizeBytesize" (exports "BitsizeBytesize")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "p" (ident "pixel")) (var-decl "raw" (bits-type (int-lit 32))) (loop
          (seq (recv (ident "L") (ident "p")) (assign (ident "raw") (int-lit 0)) (send (ident "R") (ident "raw")))))))))))
