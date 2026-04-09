(cast3-file
  (interface "LargeNumbers"
    (const-def "A" (int-lit 9223372036854775807))
    (const-def "B" (int-lit 9223372036854775808))
    (const-def "C" (int-lit 18446744073709551615))
    (const-def "D" (int-lit 18446744073709551616))
    (const-def "E" (int-lit 340282366920938463463374607431768211456))
    (const-def "SMALL" (int-lit 0))
    (const-def "ONE" (int-lit 1))
    (const-def "HEX" (hex-lit -1))))
