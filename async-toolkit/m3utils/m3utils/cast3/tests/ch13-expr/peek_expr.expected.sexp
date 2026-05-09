(cast3-file
  (interface "PeekExpr"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PeekExpr" (exports "PeekExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (#t (sequence (assign (id x) (peek (id L))) (recv (id L) (id x)) (send (id R) (id x)))))))))))
