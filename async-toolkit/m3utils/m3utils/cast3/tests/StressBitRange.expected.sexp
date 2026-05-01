(cast3-file
  (interface "StressBitRange"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "StressBitRange" (exports "StressBitRange")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 ())) (seq (assign (id x) 42) (send (id R) (bits (id x) 15 8))))))))))
