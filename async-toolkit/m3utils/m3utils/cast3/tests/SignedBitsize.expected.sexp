(cast3-file
  (interface "SignedBitsize"
    (type-def narrow (integer #f #t () ((- 3) 3)))
    (type-def byte (integer #f #t () ((- 128) 127)))
    (const-def NARROW_BITS (bitsize (id narrow)))
    (const-def BYTE_BITS (bitsize (id byte)))
    (type-opaque T (process-type
        (port A - (id narrow))
        (port B - (id byte))
        (port NarrowSize + (integer #f #f 8 (0 255)))
        (port ByteSize + (integer #f #f 8 (0 255))))))
  (module "SignedBitsize" (exports "SignedBitsize")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id a) (id narrow) none)) (var1 (decl1 (id b) (id byte) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (send (id NarrowSize) (id NARROW_BITS)) (send (id ByteSize) (id BYTE_BITS)))))))))))
