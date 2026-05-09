(cast3-file
  (interface "BitsizeBytesize"
    (type-def word (integer #f #f 32 ()))
    (type-def byte (integer #f #f 8 ()))
    (type-def nibble (integer #f #f 9 ()))
    (const-def W32 (bitsize (id word)))
    (const-def W8 (bitsize (id byte)))
    (const-def B8 (bytesize (id byte)))
    (const-def B9 (bytesize (id nibble)))))
