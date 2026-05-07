(cast3-file
  (interface "EnumFuncs"
    (type-def "day" (enum-type "mon" "tue" "wed" "thu" "fri" "sat" "sun"))
    (type-opaque "T" (process-type
        (port "D" - (id day))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "EnumFuncs" (exports "EnumFuncs")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id d) (id day) none)) (var1 (decl1 (id r) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id D) (id d)) (assign (id r) (apply (id ord) (id d))) (assign (id r) (apply (id ord) (first (id day)))) (assign (id r) (apply (id ord) (last (id day)))) (nondet-if
                ((!= (id d) (last (id day)))
                  (assign (id d) (apply (id succ) (id d))))
                ((== (id d) (last (id day)))
                  (assign (id d) (first (id day))))) (send (id R) (id r))))))))))
