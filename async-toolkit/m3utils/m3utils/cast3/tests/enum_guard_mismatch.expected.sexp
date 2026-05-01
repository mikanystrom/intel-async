(cast3-file
  (interface "EnumGuard"
    (type-def "state" (enum-type "idle" "running" "done"))
    (type-def "mode" (enum-type "idle" "burst" "single"))
    (type-opaque "T" (process-type
        (port "S" - (id state)))))
  (module "EnumGuard" (exports "EnumGuard")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "s" (id state)) (var-decl "m" (id mode)) (seq (assign (id m) (member-access (id mode) idle)) (loop
          (seq (recv (id S) (id s)) (sel
                (guard (== (id s) (id m))
                  (skip)))))))))))))
