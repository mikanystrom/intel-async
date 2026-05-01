(cast3-file
  (interface "SendWrongType"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "SendWrongType" (exports "SendWrongType")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 16 ())) (seq (assign (id x) 0) (send (id R) (id x))))))))))
