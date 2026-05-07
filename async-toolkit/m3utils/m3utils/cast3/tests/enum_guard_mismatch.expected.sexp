(cast3-file
  (interface "EnumGuard"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "mode" (enum-type "idle" "burst" "single"))
    (type-opaque "T" (process-type
        (port "S" - (id state)))))
  (module "EnumGuard" (exports "EnumGuard")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (id state) none)) (var1 (decl1 (id m) (id mode) none)) (sequence (assign (id m) (member-access (id mode) idle)) (do
          (sequence (recv (id S) (id s)) (nondet-if
                ((== (id s) (id m))
                  skip)))))))))))
