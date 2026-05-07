(cast3-file
  (interface "OpAssignRange"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "OpAssignRange" (exports "OpAssignRange")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (if
                ((== (id x) 0)
                  (send (id R) (id x)))
                (else
                  (sequence (assign (id x) (- (id x) 1)) (send (id R) (id x))))))))))))
