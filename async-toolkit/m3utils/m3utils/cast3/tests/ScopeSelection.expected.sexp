(cast3-file
  (interface "ScopeSelection"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ScopeSelection" (exports "ScopeSelection")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id L) (id x)) (nondet-if
                (guard (> (id x) 100)
                  (sequence (var1 (decl1 (id big) (integer #f #f 8 (0 255)) none)) (sequence (assign (id big) (id x)) (send (id R) (id big)))))
                (guard (<= (id x) 100)
                  (sequence (var1 (decl1 (id small) (integer #f #f 8 (0 255)) none)) (sequence (assign (id small) (+ (id x) 1)) (send (id R) (id small))))))))))))))
