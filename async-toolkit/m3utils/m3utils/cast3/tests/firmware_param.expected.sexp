(cast3-file
  (interface "Firmware"
    (const-def "SIZE" (int-lit 256))
    (type-def "instr" (bits-type (int-lit 32))))
  (generic-interface "CPU" (params (param-interface "FW"))
    (type-opaque "T"
      (process-type
        (port "Addr" + (nat-type (int-lit 0) (sub (qualified "FW" "SIZE") (int-lit 1))))
        (port "Instr" - (qualified-type "FW" "instr")))))
  (generic-module "CPU" (params (param-interface "FW")) (exports "CPU")
    (reveal "T" (process
      (chp
        (seq
          (var-decl-init "pc"
            (nat-type (int-lit 0) (sub (qualified "FW" "SIZE") (int-lit 1)))
            (int-lit 0))
          (loop
            (seq
              (send (ident "Addr") (ident "pc"))
              (var-decl "i" (qualified-type "FW" "instr"))
              (recv (ident "Instr") (ident "i"))
              (print (ident "i"))
              (assign (ident "pc")
                (mod (add (ident "pc") (int-lit 1)) (qualified "FW" "SIZE"))))))))))
  (interface-inst "FirmwareCPU" "CPU" (actuals (ident "Firmware"))))
