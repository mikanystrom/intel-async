(cast3-file
  (interface "SendWrongType"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "SendWrongType" (exports "SendWrongType")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 16 ())) (sequence (assign (id x) 0) (send (id R) (id x))))))))))
