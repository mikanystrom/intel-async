(cast3-file
  (interface "SharedWriteOnly"
    (type-opaque T (process-type
        (strap-port status - (integer #f #f 2 (0 3)))
        (port L - (integer #f #f 8 (0 255))))))
  (module "SharedWriteOnly" (exports "SharedWriteOnly")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id status) 1) (do
          (#t (sequence (recv (id L) (id x)) (assign (id status) 2)))))))))))
