(cast3-file
  (interface "PercentSlash"
    (const-def HALF 50)
    (const-def REM 2)
    (const-def BIG 6148914691236517205)
    (type-opaque T (process-type
        (port A - (integer #f #f 16 (0 65535)))
        (port Q + (integer #f #f 16 (0 65535)))
        (port R + (integer #f #f 16 (0 65535))))))
  (module "PercentSlash" (exports "PercentSlash")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id q) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id r) (integer #f #f 16 (0 65535)) none)) (do
          (#t (sequence (recv (id A) (id a)) (assign (id q) (/ (id a) 7)) (assign (id r) (% (id a) 7)) (send (id Q) (id q)) (send (id R) (id r)))))))))))
