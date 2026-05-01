(cast3-file
  (interface "ErrReadOutput"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrReadOutput" (exports "ErrReadOutput")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (recv (id R) (id x)))))))))
