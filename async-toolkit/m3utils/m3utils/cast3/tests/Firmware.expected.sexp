(cast3-file
  (interface "Firmware"
    (const-def "SIZE" 256)
    (type-def "instr" (integer #f #f 32 ())))
  (generic-interface "CPU" (params (param-interface "FW"))
    (type-opaque "T" (process-type
        (port "Addr" + (integer #f #f () (0 (- (member-access (id FW) SIZE) 1))))
        (port "Instr" - (member-access (id FW) instr)))))
  (module "CPU" (exports "CPU")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "pc" (integer #f #f () (0 (- (member-access (id FW) SIZE) 1)))) (sequence (assign (id pc) 0) (do
          (sequence (send (id Addr) (id pc)) (chp-block (sequence (var-decl "i" (member-access (id FW) instr)) (sequence (recv (id Instr) (id i)) (eval (apply (id print) (id i))) (assign (id pc) (% (+ (id pc) 1) (member-access (id FW) SIZE)))))))))))))))
  (interface-inst "FirmwareCPU" (instantiated-type (id CPU) (actuals (id Firmware)))
))
