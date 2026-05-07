(cast3-file
  (interface "ContractGuarantee"
    (type-opaque "T" (process-type
        (port "Count" + (integer #f #f 8 (0 255)))))
    (ghost-var "n" (integer #f #f () ()))
    (guarantee "monotone" (>= (id n) 0)))
  (module "ContractGuarantee" (exports "ContractGuarantee")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (sequence (ghost-assign (id n) 0) (assign (id i) 0) (do
          (nondet-if
                ((< (id i) 10)
                  (sequence (ghost-assign (id n) (+ (id n) 1)) (send (id Count) (id i)) (assign (id i) (+ (id i) 1)))))))))))))
