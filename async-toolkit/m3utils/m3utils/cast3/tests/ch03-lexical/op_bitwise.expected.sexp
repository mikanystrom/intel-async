(cast3-file
  (interface "OpBitwise"
    (const-def "a" (bit-and (hex-lit 255) (hex-lit 15)))
    (const-def "b" (bit-or (hex-lit 240) (hex-lit 15)))
    (const-def "c" (bit-xor (hex-lit 255) (hex-lit 15)))
    (const-def "d" (bit-not (hex-lit 255)))))
