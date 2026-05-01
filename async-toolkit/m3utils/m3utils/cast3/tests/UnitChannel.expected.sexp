(cast3-file
  (interface "UnitChannel"
    (type-opaque "T" (process-type
        (port "Trigger" - (boolean #f))
        (port "Ack" + (boolean #f)))))
  (module "UnitChannel" (exports "UnitChannel")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "t" (boolean #f)) (loop
          (seq (recv (id Trigger) (id t)) (send (id Ack) #t))))))))))
