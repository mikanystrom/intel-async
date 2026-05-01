(cast3-file
  (interface "VarAtUse"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 16 (0 65535)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "VarAtUse" (exports "VarAtUse")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (integer #f #f 16 (0 65535))) (var-decl "lo" (integer #f #f 8 (0 255))) (var-decl "hi" (integer #f #f 8 (0 255))) (seq (recv (id L) (id x)) (assign (id lo) (% (id x) 256)) (assign (id hi) (/ (id x) 256)) (sel
                (guard (> (id hi) 0)
                  (send (id R) (id hi)))
                (guard (== (id hi) 0)
                  (send (id R) (id lo)))))))))))))
