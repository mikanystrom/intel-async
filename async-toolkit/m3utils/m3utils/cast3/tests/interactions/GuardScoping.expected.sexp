(cast3-file
  (interface "GuardScoping"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "GuardScoping" (exports "GuardScoping")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id L) (id x)) (if
                ((< (id x) 128)
                  (sequence (var1 (decl1 (id lo) (integer #f #f 8 (0 255)) none)) (sequence (assign (id lo) (* (id x) 2)) (send (id R) (id lo)))))
                (else
                  (sequence (var1 (decl1 (id hi) (integer #f #f 8 ()) none)) (sequence (assign (id hi) (bits (id x) 7 0)) (send (id R) (id hi))))))))))))))
