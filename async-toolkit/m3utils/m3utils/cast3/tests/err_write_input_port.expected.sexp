(cast3-file
  (interface "ErrWriteInput"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255))))))
  (module "ErrWriteInput" (exports "ErrWriteInput")
    (reveal (id T) (process
      (process-type
        (port "L" - (integer #f #f 8 (0 255))))
      (chp
        (chp-block (send (id L) 42)))))))
