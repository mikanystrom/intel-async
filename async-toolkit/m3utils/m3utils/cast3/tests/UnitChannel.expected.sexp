(cast3-file
  (interface "UnitChannel"
    (type-opaque T (process-type
        (port Trigger - (boolean #f))
        (port Ack + (boolean #f)))))
  (module "UnitChannel" (exports "UnitChannel")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id t) (boolean #f) none)) (do
          (#t (sequence (recv (id Trigger) (id t)) (send (id Ack) #t))))))))))
