(cast3-file
  (interface "BitsizeBytesize"
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "byte" (bits-type (int-lit 8)))
    (type-def "nibble" (bits-type (int-lit 9)))
    (const-def "W32" (bitsize (ident "word")))
    (const-def "W8" (bitsize (ident "byte")))
    (const-def "B8" (bytesize (ident "byte")))
    (const-def "B9" (bytesize (ident "nibble")))))
