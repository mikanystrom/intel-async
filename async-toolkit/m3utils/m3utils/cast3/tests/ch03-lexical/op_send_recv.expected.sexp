(cast3-file
  (interface "OpSendRecv"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "OpSendRecv" (exports "OpSendRecv")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
                ((probe (id L))
                  (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
