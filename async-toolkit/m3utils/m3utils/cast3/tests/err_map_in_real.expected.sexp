(cast3-file
  (interface "ErrMapReal"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrMapReal" (exports "ErrMapReal")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "mem" (map-type (integer #f #f 8 (0 255)) (integer #f #f 32 ()))) (send (id R) 0))))))))
