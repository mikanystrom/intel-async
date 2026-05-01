(cast3-file
  (interface "BitsNatPort"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "BitsNatPort" (exports "BitsNatPort")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (var-decl "y" (integer #f #f 8 (0 255))) (sequence (recv (id A) (id x)) (assign (id y) (id x)) (send (id R) (id y))))))))))
