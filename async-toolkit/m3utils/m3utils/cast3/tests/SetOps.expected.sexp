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
        (chp-block (sequence (var-decl "pending" (id irq_set)) (var-decl "mask" (id irq_set)) (var-decl "active" (id irq_set)) (do
          (nondet-if
                (guard #t
                  (sequence (recv (id Pending) (id pending)) (assign (id active) (* (id pending) (id mask))) (send (id Active) (id active)))))))))))))
