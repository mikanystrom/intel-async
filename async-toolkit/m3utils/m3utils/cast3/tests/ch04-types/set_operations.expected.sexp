(cast3-file
  (interface "SetOperations"
    (type-def "irq" (enum-type "timer" "uart" "dma" "spi"))
    (type-def "irq_set" (set-type (ident "irq")))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "SetOperations" (exports "SetOperations")
    (const-def "group_a" (set-literal (ident "irq") "irq.timer" "irq.uart"))
    (const-def "group_b" (set-literal (ident "irq") "irq.uart" "irq.dma"))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "u" (ident "irq_set")) (var-decl "i" (ident "irq_set")) (var-decl "d" (ident "irq_set")) (seq (assign (ident "u") (add (ident "group_a") (ident "group_b"))) (assign (ident "i") (mul (ident "group_a") (ident "group_b"))) (assign (ident "d") (sub (ident "group_a") (ident "group_b"))) (send (ident "R") (eq (ident "u") (add (ident "group_a") (ident "group_b"))))))))))))
