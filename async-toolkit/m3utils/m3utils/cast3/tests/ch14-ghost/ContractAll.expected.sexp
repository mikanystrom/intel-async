(cast3-file
  (interface "ContractAll"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var total (integer #f #f () ()))
    (ghost-var count (integer #f #f () ()))
    (assume nonneg_input (>= (id total) 0))
    (guarantee output_valid (>= (id count) 0))
    (invariant consistency (>= (id total) (id count))))
  (module "ContractAll" (exports "ContractAll")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (ghost-assign (id total) 0) (ghost-assign (id count) 0) (do
          (#t (sequence (recv (id L) (id x)) (ghost-assign (id total) (+ (id total) (id x))) (ghost-assign (id count) (+ (id count) 1)) (send (id R) (id x))))))))))))
