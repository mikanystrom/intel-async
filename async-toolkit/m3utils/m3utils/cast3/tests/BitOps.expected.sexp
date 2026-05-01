(cast3-file
  (interface "BitOps"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 32 ()))
        (port "R" + (integer #f #f 32 ())))))
  (module "BitOps" (exports "BitOps")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f 32 ())) (var-decl "hi" (integer #f #f 16 ())) (var-decl "lo" (integer #f #f 16 ())) (var-decl "swapped" (integer #f #f 32 ())) (sequence (recv (id L) (id x)) (assign (id hi) (bits (id x) 31 16)) (assign (id lo) (bits (id x) 15 0)) (assign (id swapped) (| (<< (id lo) 16) (id hi))) (send (id R) (^ (id swapped) 3735928559)))))))))))
