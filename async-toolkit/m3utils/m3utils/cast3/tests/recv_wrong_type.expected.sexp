(cast3-file
  (interface "RecvWrongType"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ())))))
  (module "RecvWrongType" (exports "RecvWrongType")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 16 ())) (recv (id L) (id x)))))))))
