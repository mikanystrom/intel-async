(cast3-file
  (interface "Arbiter"
    (type-def port_id (enum-type p0 p1 p2 p3))
    (type-opaque T (process-type
        (port R0 - (integer #f #f 8 ()))
        (port R1 - (integer #f #f 8 ()))
        (port R2 - (integer #f #f 8 ()))
        (port R3 - (integer #f #f 8 ()))
        (port Grant + (integer #f #f 8 ()))
        (port Winner + (id port_id)))))
  (module "Arbiter" (exports "Arbiter")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id priority) (id port_id) none)) (ghost-var-decl "grant_count" (integer #f #f () ())) (sequence (assign (id priority) (member-access (id port_id) p0)) (ghost-assign (id grant_count) 0) (do
          (nondet-if
                (guard (probe (& (id R0) (== (id priority) (member-access (id port_id) p0))))
                  (sequence (var1 (decl1 (id d) (integer #f #f 8 ()) none)) (sequence (recv (id R0) (id d)) (send (id Grant) (id d)) (send (id Winner) (member-access (id port_id) p0)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id))))))))
                (guard (probe (& (id R1) (== (id priority) (member-access (id port_id) p1))))
                  (sequence (var1 (decl1 (id d) (integer #f #f 8 ()) none)) (sequence (recv (id R1) (id d)) (send (id Grant) (id d)) (send (id Winner) (member-access (id port_id) p1)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id))))))))
                (guard (probe (& (id R2) (== (id priority) (member-access (id port_id) p2))))
                  (sequence (var1 (decl1 (id d) (integer #f #f 8 ()) none)) (sequence (recv (id R2) (id d)) (send (id Grant) (id d)) (send (id Winner) (member-access (id port_id) p2)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id))))))))
                (guard (probe (& (id R3) (== (id priority) (member-access (id port_id) p3))))
                  (sequence (var1 (decl1 (id d) (integer #f #f 8 ()) none)) (sequence (recv (id R3) (id d)) (send (id Grant) (id d)) (send (id Winner) (member-access (id port_id) p3)) (ghost-assign (id grant_count) (+ (id grant_count) 1)) (nondet-if
                (guard (!= (id priority) (last (id port_id)))
                  (assign (id priority) (apply (id succ) (id priority))))
                (guard (== (id priority) (last (id port_id)))
                  (assign (id priority) (first (id port_id)))))))))))))))))
