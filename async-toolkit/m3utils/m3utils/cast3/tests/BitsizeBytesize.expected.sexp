(cast3-file
  (interface "BitsizeBytesize"
    (type-def pixel (record-type
        (field "r" (integer #f #f 8 (0 255)))
        (field "g" (integer #f #f 8 (0 255)))
        (field "b" (integer #f #f 8 (0 255)))
        (field "a" (integer #f #f 8 (0 255)))))
    (type-def byte (integer #f #f 8 (0 255)))
    (const-def PIXEL_BITS (bitsize (id pixel)))
    (const-def PIXEL_BYTES (bytesize (id pixel)))
    (const-def NAT8_BITS (bitsize (id byte)))
    (type-opaque T (process-type
        (port L - (id pixel))
        (port R + (integer #f #f (id PIXEL_BITS) ())))))
  (module "BitsizeBytesize" (exports "BitsizeBytesize")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id p) (id pixel) none)) (var1 (decl1 (id raw) (integer #f #f 32 ()) none)) (do
          (#t (sequence (recv (id L) (id p)) (assign (id raw) 0) (send (id R) (id raw)))))))))))
