(cast3-file
  (interface "Firmware"
    (const-def "SIZE" (int-lit 256))
    (type-def "instr" (bits-type (int-lit 32))))
  (generic-interface "CPU" (params (param-interface "FW"))
    (type-opaque "T" (process-type
        (port "Addr" + (nat-type (int-lit 0) (sub (field-access (ident "FW") "SIZE") (int-lit 1))))
        (port "Instr" - (field-access (ident "FW") "instr")))))
  (module "CPU" (exports "CPU")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "pc" (nat-type (int-lit 0) (sub (field-access (ident "FW") "SIZE") (int-lit 1)))) (seq (assign (ident "pc") (int-lit 0)) (loop
          (seq (send (ident "Addr") (ident "pc")) (chp-block (seq (var-decl "i" (field-access (ident "FW") "instr")) (seq (recv (ident "Instr") (ident "i")) (print (ident "i")) (assign (ident "pc") (mod (add (ident "pc") (int-lit 1)) (field-access (ident "FW") "SIZE")))))))))))))))
  (interface-inst "FirmwareCPU" (instantiated-type (ident "CPU") (actuals (ident "Firmware")))
))
