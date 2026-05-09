(cast3-file
  (generic-interface "Buffer" (params (param-nat W))
    (type-opaque T (process-type
        (port L - (integer #f #f (id W) ()))
        (port R + (integer #f #f (id W) ())))))
  (interface-inst "Buffer8" (instantiated-type (id Buffer) (actuals 8))
)
  (module "Buffer" (exports "Buffer")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f (id W) ()) none)) (sequence (recv (id L) (id x)) (eval (apply (id assert) (>= (id x) 0) "received value non-negative")) (send (id R) (id x)))))))))))
