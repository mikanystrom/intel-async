(cast3-file
  (interface "BitOps"
    (type-opaque T (process-type
        (port L - (integer #f #f 32 ()))
        (port R + (integer #f #f 32 ())))))
  (module "BitOps" (exports "BitOps")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 32 ()) none)) (var1 (decl1 (id hi) (integer #f #f 16 ()) none)) (var1 (decl1 (id lo) (integer #f #f 16 ()) none)) (var1 (decl1 (id swapped) (integer #f #f 32 ()) none)) (sequence (recv (id L) (id x)) (assign (id hi) (bits (id x) 31 16)) (assign (id lo) (bits (id x) 15 0)) (assign (id swapped) (| (<< (id lo) 16) (id hi))) (send (id R) (^ (id swapped) 3735928559)))))))))))
