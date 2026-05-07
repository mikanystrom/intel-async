(cast3-file
  (interface "AbortStmt"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "AbortStmt" (exports "AbortStmt")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (if
                (#t
                  (eval (apply (id abort))))
                (else
                  (send (id R) (id x)))))))))))
