(cast3-file
  (interface "WriteInput"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255))))))
  (module "WriteInput" (exports "WriteInput")
    (reveal (id T) (process
      (chp
        (send (id L) 42))))))
