(cast3-file
  (interface "PortTest"
    (type-opaque "T" (process-type
        (port "DataIn" - (integer #f #f 8 ()))
        (port "DataOut" + (integer #f #f 8 ()))
        (port "Status" + (boolean #f))
        (port "Config" - (integer #f #f 4 (0 15))))))
  (module "PortTest" (exports "PortTest")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (var-decl "cfg" (integer #f #f 4 (0 15))) (sequence (recv (id Config) (id cfg)) (do
          (sequence (recv (id DataIn) (id x)) (send (id DataOut) (id x)) (send (id Status) #t)))))))))))
