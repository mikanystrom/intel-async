(cast3-file
  (interface "EmptyMod"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "EmptyMod" (exports "EmptyMod")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
