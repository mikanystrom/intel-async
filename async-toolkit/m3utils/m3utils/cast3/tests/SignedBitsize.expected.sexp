(cast3-file
  (interface "SignedBitsize"
    (type-def "narrow" (int-type (neg (int-lit 3)) (int-lit 3)))
    (type-def "byte" (int-type (neg (int-lit 128)) (int-lit 127)))
    (const-def "NARROW_BITS" (bitsize (ident "narrow")))
    (const-def "BYTE_BITS" (bitsize (ident "byte")))
    (type-opaque "T" (process-type
        (port "A" - (ident "narrow"))
        (port "B" - (ident "byte"))
        (port "NarrowSize" + (nat-sugar-type (int-lit 8)))
        (port "ByteSize" + (nat-sugar-type (int-lit 8))))))
  (module "SignedBitsize" (exports "SignedBitsize")
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (ident "narrow")) (var-decl "b" (ident "byte")) (seq (recv (ident "A") (ident "a")) (recv (ident "B") (ident "b")) (send (ident "NarrowSize") (ident "NARROW_BITS")) (send (ident "ByteSize") (ident "BYTE_BITS")))))))))))
