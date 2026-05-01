(cast3-file
  (interface "ErrTypeMismatchAssign"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrTypeMismatchAssign" (exports "ErrTypeMismatchAssign")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (chp-block (sequence (var-decl "x" (boolean #f)) (sequence (assign (id x) 42) (send (id R) 0)))))))))
