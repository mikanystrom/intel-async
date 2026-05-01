(cast3-file
  (interface "SetOps"
    (type-def "irq" (enum-type "timer" "uart" "spi" "i2c" "dma"))
    (type-def "irq_set" (set-type (id irq)))
    (type-opaque "T" (process-type
        (port "Pending" - (id irq_set))
        (port "Active" + (id irq_set)))))
  (module "SetOps" (exports "SetOps")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "pending" (id irq_set)) (var-decl "mask" (id irq_set)) (var-decl "active" (id irq_set)) (loop
          (sel
                (guard #t
                  (seq (recv (id Pending) (id pending)) (assign (id active) (* (id pending) (id mask))) (send (id Active) (id active)))))))))))))
