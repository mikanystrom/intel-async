(cast3-file
  (interface "ArrayOobConst"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ArrayOobConst" (exports "ArrayOobConst")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "buf" (array-type (subrange-type 0 3) (integer #f #f 8 (0 255)))) (send (id R) (array-access (id buf) 4)))))))))
