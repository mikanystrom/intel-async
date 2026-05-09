(cast3-file
  (interface "SetIntf"
    (type-def op (enum-type ADD SUB MUL))
    (const-def arith_ops (set-literal (id op) op.ADD op.SUB op.MUL))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
