(cast3-file
  (interface "OpsTernary"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 16 (0 65535))))))
  (module "OpsTernary" (exports "OpsTernary")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id y) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id r) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id x) 5) (assign (id y) 10) (if
                ((> (id x) (id y))
                  (assign (id r) (id x)))
                (else
                  (assign (id r) (id y)))) (send (id R) (id r)))))))))
