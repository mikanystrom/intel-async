(cast3-file
  (interface "ProbeOutput"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "P" + (integer #f #f 8 ()))
        (port "Q" + (integer #f #f 8 ())))))
  (module "ProbeOutput" (exports "ProbeOutput")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (sequence (recv (id L) (id x)) (if
                ((probe (id P))
                  (send (id P) (id x)))
                ((probe (id Q))
                  (send (id Q) (id x))))))))))))
