(cast3-file
  (interface "SetOps"
    (type-def "irq" (enum-type "timer" "uart" "spi" "i2c" "dma"))
    (type-def "irq_set" (set-type (ident "irq")))
    (type-opaque "T" (process-type
        (port "Pending" - (ident "irq_set"))
        (port "Active" + (ident "irq_set")))))
  (module "SetOps" (exports "SetOps")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "pending" (ident "irq_set")) (var-decl "mask" (ident "irq_set")) (var-decl "active" (ident "irq_set")) (loop
          (sel
                (guard (bool-lit #t)
                  (seq (recv (ident "Pending") (ident "pending")) (assign (ident "active") (mul (ident "pending") (ident "mask"))) (send (ident "Active") (ident "active")))))))))))))
