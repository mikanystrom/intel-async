(cast3-file
  (interface "SetBasic"
    (type-def "irq" (enum-type "timer" "uart" "dma" "spi"))
    (type-def "irq_set" (set-type (named-type "irq")))))
