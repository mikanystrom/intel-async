(cast3-file
  (interface "ReplGuardInSel"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ReplGuardInSel" (exports "ReplGuardInSel")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (if
                (repl-det-guard "i" (range 0 (- 4 1))
                ((== (id x) (id i))
                  (send (id R) (id i))))
                (else
                  (send (id R) 255))))))))))
