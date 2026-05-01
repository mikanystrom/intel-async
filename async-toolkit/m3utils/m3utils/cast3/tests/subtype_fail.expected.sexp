(cast3-file
  (interface "SubtypeFail"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 10 (0 999)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "SubtypeFail" (exports "SubtypeFail")
    (reveal (id T) (process
      (chp
        (loop
          (chp-block (seq (var-decl "x" (integer #f #f 10 (0 999))) (seq (recv (id L) (id x)) (send (id R) (id x)))))))))))
