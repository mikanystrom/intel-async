(cast3-file
  (interface "EnumGuard"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "mode" (enum-type "idle" "burst" "single"))
    (type-opaque "T" (process-type
        (port "S" - (id state)))))
  (module "EnumGuard" (exports "EnumGuard")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "s" (id state)) (var-decl "m" (id mode)) (sequence (assign (id m) (member-access (id mode) idle)) (do
          (sequence (recv (id S) (id s)) (nondet-if
                (guard (== (id s) (id m))
                  skip))))))))))))
