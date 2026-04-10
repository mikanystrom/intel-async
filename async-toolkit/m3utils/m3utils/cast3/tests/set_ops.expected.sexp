(cast3-file
  (interface "SetOps"
    (type-def "irq" (enum-type "timer" "uart" "spi" "i2c" "dma"))
    (type-def "irq_set" (set-type (named-type "irq")))
    (type-opaque "T" (process-type
        (port "Pending" - (named-type "irq_set"))
        (port "Active" + (named-type "irq_set")))))
  (module "SetOps" (exports "SetOps")
    (reveal "T" (process
      (chp
        (seq (var-decl "pending" (named-type "irq_set")) (var-decl "mask" (named-type "irq_set")) (var-decl "active" (named-type "irq_set")) (loop
          (sel
                (guard (bool-lit true)
                  (seq (recv (ident "Pending") (ident "pending")) (assign (ident "active") (mul (ident "pending") (ident "mask"))) (send (ident "Active") (ident "active"))))))))))))
