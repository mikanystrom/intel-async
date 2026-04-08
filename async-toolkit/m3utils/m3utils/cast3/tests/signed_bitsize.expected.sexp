(cast3-file
  (interface "SignedBitsize"
    (type-def "narrow" (int-type (neg (int-lit 3)) (int-lit 3)))
    (type-def "byte" (int-type (neg (int-lit 128)) (int-lit 127)))
    (const-def "NARROW_BITS" (bitsize (named-type "narrow")))
    (const-def "BYTE_BITS" (bitsize (named-type "byte")))
    (type-opaque "T" (process-type
        (port "A" - (named-type "narrow"))
        (port "B" - (named-type "byte"))
        (port "NarrowSize" + (nat-sugar-type (int-lit 8)))
        (port "ByteSize" + (nat-sugar-type (int-lit 8))))))
  (module "SignedBitsize" (exports "SignedBitsize")
    (reveal "T" (process
      (chp
        (loop
          (seq
            (var-decl "a" (named-type "narrow"))
            (var-decl "b" (named-type "byte"))
            (recv (ident "A") (ident "a"))
            (recv (ident "B") (ident "b"))
            (send (ident "NarrowSize") (ident "NARROW_BITS"))
            (send (ident "ByteSize") (ident "BYTE_BITS")))))))))
