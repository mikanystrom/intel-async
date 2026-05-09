(cast3-file
  (interface "PragmaStmt"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PragmaStmt" (exports "PragmaStmt")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (pragma max_cycles (3)) (send (id R) (id x)))))))))
