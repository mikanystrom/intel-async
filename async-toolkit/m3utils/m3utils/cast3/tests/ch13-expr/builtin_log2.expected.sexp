(cast3-file
  (interface "BuiltinLog2"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BuiltinLog2" (exports "BuiltinLog2")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (send (ident "R") (call "log2" (int-lit 256)))))))))
