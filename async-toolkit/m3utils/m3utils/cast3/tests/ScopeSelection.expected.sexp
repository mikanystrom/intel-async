(cast3-file
  (interface "ScopeSelection"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ScopeSelection" (exports "ScopeSelection")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (loop
          (seq (recv (id L) (id x)) (sel
                (guard (> (id x) 100)
                  (chp-block (seq (var-decl "big" (integer #f #f 8 (0 255))) (seq (assign (id big) (id x)) (send (id R) (id big))))))
                (guard (<= (id x) 100)
                  (chp-block (seq (var-decl "small" (integer #f #f 8 (0 255))) (seq (assign (id small) (+ (id x) 1)) (send (id R) (id small))))))))))))))))
