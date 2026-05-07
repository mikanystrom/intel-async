(cast3-file
  (interface "VarAtUse"
    (type-opaque T (process-type
        (port L - (integer #f #f 16 (0 65535)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "VarAtUse" (exports "VarAtUse")
    (reveal (id T) (process
      (chp
        (do
          (sequence (var1 (decl1 (id x) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id lo) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id hi) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (assign (id lo) (% (id x) 256)) (assign (id hi) (/ (id x) 256)) (nondet-if
                (guard (> (id hi) 0)
                  (send (id R) (id hi)))
                (guard (== (id hi) 0)
                  (send (id R) (id lo))))))))))))
