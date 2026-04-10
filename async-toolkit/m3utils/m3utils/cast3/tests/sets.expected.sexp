(cast3-file
  (interface "IrqCtl"
    (type-def "irq" (enum-type "timer" "uart" "spi" "gpio"))
    (type-opaque "T" (process-type
        (port "Pending" - (set-type (named-type "irq")))
        (port "Mask" - (set-type (named-type "irq")))
        (port "Active" + (set-type (named-type "irq"))))))
  (module "IrqCtl" (exports "IrqCtl")
    (reveal "T" (process
      (chp
        (loop
          (sel
                (guard (bool-lit true)
                  (seq (var-decl "p" (set-type (named-type "irq"))) (var-decl "m" (set-type (named-type "irq"))) (recv (ident "Pending") (ident "p")) (recv (ident "Mask") (ident "m")) (var-decl "a" (set-type (named-type "irq"))) (assign (ident "a") (mul (ident "p") (ident "m"))) (send (ident "Active") (add (ident "a") (ident "p"))))))))))))
