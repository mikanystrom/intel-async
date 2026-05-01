(cast3-file
  (interface "StressDupVar"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "StressDupVar" (exports "StressDupVar")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "x" (integer #f #f 16 ())) (send (id R) (id x)))))))))
