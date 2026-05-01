(cast3-file
  (interface "MemLevel"
    (type-def "ConcreteMem" (array-type (subrange-type 0 255) (integer #f #f 8 ())))
    (type-def "AbstractMem" (array-type (subrange-type 0 255) (integer #f #f () ())))
    (type-opaque "T" (process-type)))
  (module "MemLevel" (exports "MemLevel")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (sequence (assign (id x) 42) (eval (apply (id print) (id x)))))))))))
