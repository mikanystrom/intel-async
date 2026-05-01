(cast3-file
  (interface "EnumFuncs"
    (type-def "day" (enum-type "mon" "tue" "wed" "thu" "fri" "sat" "sun"))
    (type-opaque "T" (process-type
        (port "D" - (id day))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "EnumFuncs" (exports "EnumFuncs")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "d" (id day)) (var-decl "r" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id D) (id d)) (assign (id r) (apply (id ord) (id d))) (assign (id r) (apply (id ord) (first (id day)))) (assign (id r) (apply (id ord) (last (id day)))) (nondet-if
                (guard (!= (id d) (last (id day)))
                  (assign (id d) (apply (id succ) (id d))))
                (guard (== (id d) (last (id day)))
                  (assign (id d) (first (id day))))) (send (id R) (id r)))))))))))
