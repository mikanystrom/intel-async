(cast3-file
  (interface "Adder"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "S" + (integer #f #f 8 (0 255))))))
  (module "Adder" (exports "Adder")
    (reveal (id T) (process
      (chp
        (do
          (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id A) (id x)) (send (id S) (id x)))))))))))
