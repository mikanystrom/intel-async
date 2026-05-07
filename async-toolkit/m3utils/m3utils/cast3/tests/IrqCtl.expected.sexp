(cast3-file
  (interface "IrqCtl"
    (type-def "irq" (enum-type "timer" "uart" "spi" "gpio"))
    (type-opaque "T" (process-type
        (port "Pending" - (set-type (id irq)))
        (port "Mask" - (set-type (id irq)))
        (port "Active" + (set-type (id irq))))))
  (module "IrqCtl" (exports "IrqCtl")
    (reveal (id T) (process
      (chp
        (do
          (nondet-if
                (#t
                  (sequence (var1 (decl1 (id p) (set-type (id irq)) none)) (var1 (decl1 (id m) (set-type (id irq)) none)) (var1 (decl1 (id a) (set-type (id irq)) none)) (sequence (recv (id Pending) (id p)) (recv (id Mask) (id m)) (assign (id a) (* (id p) (id m))) (send (id Active) (+ (id a) (id p)))))))))))))
