(cast3-file
  (interface "ContractAssume"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255)))))
    (ghost-var n (integer #f #f () ()))
    (assume positive_input (> (id n) 0)))
  (module "ContractAssume" (exports "ContractAssume")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
