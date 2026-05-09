(cast3-file
  (interface "ClosureForwardRef"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ClosureForwardRef" (exports "ClosureForwardRef")
    (const-def MASK 255)
    (func-def get_mask
      (formals )
      (integer #f #f () ())
      (assign (id get_mask) (id MASK)))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id v) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id v)) (send (id R) (& (id v) (apply (id get_mask)))))))))))))
