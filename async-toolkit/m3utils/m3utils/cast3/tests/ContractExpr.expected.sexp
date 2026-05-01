(cast3-file
  (interface "ContractExpr"
    (ghost-var "input_count" (integer #f #f 32 (0 4294967295)))
    (ghost-var "output_count" (integer #f #f 32 (0 4294967295)))
    (assume "legacy_doc" "input_count never decreases")
    (assume "nonneg" (>= (id input_count) 0))
    (guarantee "rate" (<= (id output_count) (id input_count)))
    (invariant "matched" (== (id input_count) (id output_count)))
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "ContractExpr" (exports "ContractExpr")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id In) (id x)) (send (id Out) (id x)))))))))))
