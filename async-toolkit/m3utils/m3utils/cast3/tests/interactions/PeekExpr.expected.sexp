(cast3-file
  (interface "PeekExpr"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "PeekExpr" (exports "PeekExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id peeked) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id actual) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (assign (id peeked) (peek (id L))) (recv (id L) (id actual)) (send (id R) (id actual)))))))))))
