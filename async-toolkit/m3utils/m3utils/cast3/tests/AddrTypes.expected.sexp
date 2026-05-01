(cast3-file
  (interface "AddrTypes"
    (type-def "raw_addr" (integer #f #f 32 (0 4294967295)))
    (type-def "virt_addr" (integer #f #f 32 (0 4294967295)))
    (type-opaque "T" (process-type
        (port "R" - (id raw_addr))
        (port "V" + (id virt_addr)))))
  (module "AddrTypes" (exports "AddrTypes")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "r" (id raw_addr)) (seq (recv (id R) (id r)) (send (id V) (val (apply (id ord) (id r)) (id virt_addr))))))))))))
