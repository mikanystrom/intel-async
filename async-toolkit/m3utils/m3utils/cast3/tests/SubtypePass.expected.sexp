(cast3-file
  (interface "SubtypePass"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 7 (0 99)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "SubtypePass" (exports "SubtypePass")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f 7 (0 99))) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
