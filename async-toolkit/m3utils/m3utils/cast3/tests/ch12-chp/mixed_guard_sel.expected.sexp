(cast3-file
  (interface "MixedGuardSel"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "MixedGuardSel" (exports "MixedGuardSel")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (nondet-if
                ((== (id x) 0)
                  (send (id R) 100))
                (repl-nondet-guard "i" (range 0 (- 4 1))
                ((== (id x) (+ (id i) 1))
                  (send (id R) (id i))))
                (else
                  (send (id R) 255))))))))))
