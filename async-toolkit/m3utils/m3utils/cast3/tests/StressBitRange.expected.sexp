(cast3-file
  (interface "StressBitRange"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "StressBitRange" (exports "StressBitRange")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (sequence (assign (id x) 42) (send (id R) (bits (id x) 15 8))))))))))
