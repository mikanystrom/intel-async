(cast3-file
  (interface "SubrangeOps"
    (type-def "idx" (integer #f #f 4 (1 10)))
    (type-opaque "T" (process-type
        (port "L" - (id idx))
        (port "R" + (integer #f #f 32 (0 4294967295))))))
  (module "SubrangeOps" (exports "SubrangeOps")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "i" (id idx)) (var-decl "n" (id idx)) (var-decl "p" (id idx)) (seq (recv (id L) (id i)) (sel
                (guard (< (id i) (last (id idx)))
                  (assign (id n) (apply (id succ) (id i))))
                (guard (== (id i) (last (id idx)))
                  (assign (id n) (first (id idx))))) (sel
                (guard (> (id i) (first (id idx)))
                  (assign (id p) (apply (id pred) (id i))))
                (guard (== (id i) (first (id idx)))
                  (assign (id p) (last (id idx))))) (send (id R) (+ (apply (id ord) (id n)) (apply (id ord) (id p)))))))))))))
