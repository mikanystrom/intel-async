(cast3-file
  (interface "SetOperations"
    (type-def irq (enum-type timer uart dma spi))
    (type-def irq_set (set-type (id irq)))
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "SetOperations" (exports "SetOperations")
    (const-def group_a (set-literal (id irq) irq.timer irq.uart))
    (const-def group_b (set-literal (id irq) irq.uart irq.dma))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id u) (id irq_set) none)) (var1 (decl1 (id i) (id irq_set) none)) (var1 (decl1 (id d) (id irq_set) none)) (sequence (assign (id u) (+ (id group_a) (id group_b))) (assign (id i) (* (id group_a) (id group_b))) (assign (id d) (- (id group_a) (id group_b))) (send (id R) (== (id u) (+ (id group_a) (id group_b)))))))))))
