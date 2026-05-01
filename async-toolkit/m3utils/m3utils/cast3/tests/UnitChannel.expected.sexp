(cast3-file
  (interface "UnitChannel"
    (type-opaque "T" (process-type
        (port "Trigger" - (boolean #f))
        (port "Ack" + (boolean #f)))))
  (module "UnitChannel" (exports "UnitChannel")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "t" (boolean #f)) (do
          (sequence (recv (id Trigger) (id t)) (send (id Ack) #t))))))))))
