(cast3-file
  (interface "SetMembership"
    (type-def op (enum-type add sub mul halt))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (boolean #f)))))
  (module "SetMembership" (exports "SetMembership")
    (const-def arith_ops (set-literal (id op) op.add op.sub op.mul))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id code) (id op) none)) (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (assign (id code) (val (id x) (id op))) (send (id R) (set-member (id code) (id arith_ops))))))))))
