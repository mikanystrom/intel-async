(cast3-file
  (interface "StressEnumCross"
    (type-def color (enum-type red green blue))
    (type-def size (enum-type small medium large))
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "StressEnumCross" (exports "StressEnumCross")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (var1 (decl1 (id s) (id size) none)) (sequence (assign (id c) (member-access (id color) red)) (assign (id s) (id c)) (send (id R) #t))))))))
