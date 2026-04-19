(cast3-file
  (interface "SetOperations"
    (type-def "irq" (enum-type "timer" "uart" "dma" "spi"))
    (type-def "irq_set" (set-type (named-type "irq")))
    (type-opaque "T" (process-type
        (port "R" + (bool-type)))))
  (module "SetOperations" (exports "SetOperations")
    (const-def "group_a" (set-literal (named-type "irq") "timer" "uart"))
    (const-def "group_b" (set-literal (named-type "irq") "uart" "dma"))
    (reveal "T" (process
      (chp
        (seq (var-decl "u" (named-type "irq_set")) (var-decl "i" (named-type "irq_set")) (var-decl "d" (named-type "irq_set")) (assign (ident "u") (add (ident "group_a") (ident "group_b"))) (assign (ident "i") (mul (ident "group_a") (ident "group_b"))) (assign (ident "d") (sub (ident "group_a") (ident "group_b"))) (send (ident "R") (eq (ident "u") (add (ident "group_a") (ident "group_b"))))))))))
