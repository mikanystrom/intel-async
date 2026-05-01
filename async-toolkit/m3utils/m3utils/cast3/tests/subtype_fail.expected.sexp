(cast3-file
  (interface "SubtypeFail"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 10 (0 999)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "SubtypeFail" (exports "SubtypeFail")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f 10 (0 999))) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
