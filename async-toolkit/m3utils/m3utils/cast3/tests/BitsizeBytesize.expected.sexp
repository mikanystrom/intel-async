(cast3-file
  (interface "BitsizeBytesize"
    (type-def "pixel" (record-type
        (field "r" (nat-sugar-type (int-lit 8)))
        (field "g" (nat-sugar-type (int-lit 8)))
        (field "b" (nat-sugar-type (int-lit 8)))
        (field "a" (nat-sugar-type (int-lit 8)))))
    (const-def "PIXEL_BITS" (bitsize (named-type "pixel")))
    (const-def "PIXEL_BYTES" (bytesize (named-type "pixel")))
    (const-def "NAT8_BITS" (bitsize (nat-sugar-type (int-lit 8))))
    (type-opaque "T" (process-type
        (port "L" - (named-type "pixel"))
        (port "R" + (bits-type (ident "PIXEL_BITS"))))))
  (module "BitsizeBytesize" (exports "BitsizeBytesize")
    (reveal "T" (process
      (chp
        (seq (var-decl "p" (named-type "pixel")) (var-decl "raw" (bits-type (int-lit 32))) (loop
          (seq (recv (ident "L") (ident "p")) (assign (ident "raw") (int-lit 0)) (send (ident "R") (ident "raw"))))))))))
