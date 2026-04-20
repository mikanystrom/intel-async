(cast3-file
  (interface "IrqCtl"
    (type-def "irq" (enum-type "timer" "uart" "spi" "gpio"))
    (type-opaque "T" (process-type
        (port "Pending" - (set-type (ident "irq")))
        (port "Mask" - (set-type (ident "irq")))
        (port "Active" + (set-type (ident "irq"))))))
  (module "IrqCtl" (exports "IrqCtl")
    (reveal (ident "T") (process
      (chp
        (loop
          (sel
                (guard (bool-lit #t)
                  (chp-block (seq (var-decl "p" (set-type (ident "irq"))) (var-decl "m" (set-type (ident "irq"))) (var-decl "a" (set-type (ident "irq"))) (seq (recv (ident "Pending") (ident "p")) (recv (ident "Mask") (ident "m")) (assign (ident "a") (mul (ident "p") (ident "m"))) (send (ident "Active") (add (ident "a") (ident "p"))))))))))))))
