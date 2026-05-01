(cast3-file
  (interface "ScopeSelection"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ScopeSelection" (exports "ScopeSelection")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id L) (id x)) (nondet-if
                (guard (> (id x) 100)
                  (chp-block (sequence (var-decl "big" (integer #f #f 8 (0 255))) (sequence (assign (id big) (id x)) (send (id R) (id big))))))
                (guard (<= (id x) 100)
                  (chp-block (sequence (var-decl "small" (integer #f #f 8 (0 255))) (sequence (assign (id small) (+ (id x) 1)) (send (id R) (id small))))))))))))))))
