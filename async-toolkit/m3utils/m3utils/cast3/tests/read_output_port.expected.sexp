(cast3-file
  (interface "ReadOutput"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ReadOutput" (exports "ReadOutput")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (recv (id R) (id x)))))))))
