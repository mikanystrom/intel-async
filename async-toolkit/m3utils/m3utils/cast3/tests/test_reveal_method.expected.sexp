(cast3-file
  (interface "Pipe"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 16 ()))
        (port "R" + (integer #f #f 16 ())))))
  (module "Pipe" (exports "Pipe")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 16 ())) (do
          (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
