(cast3-file
  (interface "Iface"
    (type-opaque "S" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "Iface" (exports "Iface")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
