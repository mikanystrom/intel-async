(cast3-file
  (interface "StressEnumArith"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "StressEnumArith" (exports "StressEnumArith")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id c) (member-access (id color) red)) (assign (id x) (+ (id c) 1)) (send (id R) (id x)))))))))
