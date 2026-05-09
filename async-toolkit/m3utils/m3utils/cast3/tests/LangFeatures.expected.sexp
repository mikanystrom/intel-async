(cast3-file
  (interface "LangFeatures"
    (const-def FDIV (floored-div 7 2))
    (const-def FMOD (floored-mod 7 2))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))
        (port Interrupt - (nil-type)))))
  (module "LangFeatures" (exports "LangFeatures")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (assign (id x) (peek (id L))) (send (id R) (recv-expression (id L))) (send (id R) (cond-expr (> (id x) 10) (id x) 0)) (send (id R) (apply (id b2i) (> (id x) 5))))))))))))
