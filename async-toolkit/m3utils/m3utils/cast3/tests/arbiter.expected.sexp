(cast3-file
  (interface "Arbiter"
    (type-def "port_id" (enum-type "p0" "p1" "p2" "p3"))
    (type-opaque "T" (process-type
        (port "R0" - (integer #f #f 8 ()))
        (port "R1" - (integer #f #f 8 ()))
        (port "R2" - (integer #f #f 8 ()))
        (port "R3" - (integer #f #f 8 ()))
        (port "Grant" + (integer #f #f 8 ()))
        (port "Winner" + (id port_id)))))
  (module "Arbiter" (exports "Arbiter")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "priority" (id port_id)) (ghost-var-decl "grant_count" (integer #f #f () ())) (sequence (assign (id priority) (id p0)) (ghost-assign (id grant_count) 0) (do
          (nondet-if
                (guard (probe (& (id R0) (== (id priority) (id p0))))
                  (chp-block (sequence (var-decl "d" (integer #f #f 8 ())) (sequence (recv (id R0) (id d)) (send (id Grant) (id d)) (send (id Winner) (id p0)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id)))))))))
                (guard (probe (& (id R1) (== (id priority) (id p1))))
                  (chp-block (sequence (var-decl "d" (integer #f #f 8 ())) (sequence (recv (id R1) (id d)) (send (id Grant) (id d)) (send (id Winner) (id p1)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id)))))))))
                (guard (probe (& (id R2) (== (id priority) (id p2))))
                  (chp-block (sequence (var-decl "d" (integer #f #f 8 ())) (sequence (recv (id R2) (id d)) (send (id Grant) (id d)) (send (id Winner) (id p2)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id)))))))))
                (guard (probe (& (id R3) (== (id priority) (id p3))))
                  (chp-block (sequence (var-decl "d" (integer #f #f 8 ())) (sequence (recv (id R3) (id d)) (send (id Grant) (id d)) (send (id Winner) (id p3)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id)))))))))))))))))))
