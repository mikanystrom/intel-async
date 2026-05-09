(cast3-file
  (interface "ValOrdCast"
    (type-def raw_addr (integer #f #f 32 (0 4294967295)))
    (type-def virt_addr (integer #f #f 32 (0 4294967295)))
    (type-opaque T (process-type
        (port R - (id raw_addr))
        (port V + (id virt_addr)))))
  (module "ValOrdCast" (exports "ValOrdCast")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (id raw_addr) none)) (var1 (decl1 (id v) (id virt_addr) none)) (do
          (#t (sequence (recv (id R) (id r)) (assign (id v) (val (apply (id ord) (id r)) (id virt_addr))) (send (id V) (id v)))))))))))
